import 'package:axial_billing/core/errors/app_exception.dart';
import 'package:axial_billing/core/session/app_user.dart';
import 'package:axial_billing/core/session/role.dart';
import 'package:axial_billing/core/session/session.dart';
import 'package:axial_billing/data/database.dart';
import 'package:axial_billing/data/repositories/tax_rate_repository.dart';
import 'package:axial_billing/services/audit_service.dart';
import 'package:axial_billing/services/tax_rate_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late TaxRateRepository repo;
  late AuditService audit;
  late TaxRateService service;

  const AppUser adminUser = AppUser(
    id: 1,
    username: 'admin',
    fullName: 'Admin',
    role: Role.admin,
    mustChangePassword: false,
  );
  const AppUser staffUser = AppUser(
    id: 2,
    username: 'staff',
    fullName: 'Staff',
    role: Role.user,
    mustChangePassword: false,
  );

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = TaxRateRepository(db);
    audit = AuditService(db, currentUserId: () => Session.current?.id);
    service = TaxRateService(db, repo, audit);
    Session.current = adminUser;
  });

  tearDown(() async {
    Session.current = null;
    await db.close();
  });

  test('percent parsing and default naming handle decimals cleanly', () {
    expect(parseTaxPercent('0'), 0);
    expect(parseTaxPercent('18'), 1800);
    expect(parseTaxPercent('2.5'), 250);
    expect(parseTaxPercent('0.25'), 25);
    expect(parseTaxPercent('100'), 10000);

    expect(defaultTaxRateName(1800), 'GST 18%');
    expect(defaultTaxRateName(250), 'GST 2.5%');
    expect(defaultTaxRateName(25), 'GST 0.25%');

    expect(
      () => parseTaxPercent('100.01'),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errInvalidSettingValue',
        ),
      ),
    );
    expect(
      () => parseTaxPercent('12.345'),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errInvalidSettingValue',
        ),
      ),
    );
  });

  test('add tax rate 12 stores 1200 with default name and disabling hides from active list', () async {
    final TaxRateRow added = await service.add('', 1200);
    expect(added.name, 'GST 12%');
    expect(added.percentX100, 1200);
    expect(added.isActive, 1);

    final List<TaxRateRow> activeBefore = await service.list(activeOnly: true);
    expect(activeBefore.any((TaxRateRow r) => r.id == added.id), isTrue);

    await service.setActive(added.id, false);
    final List<TaxRateRow> activeAfter = await service.list(activeOnly: true);
    expect(activeAfter.any((TaxRateRow r) => r.id == added.id), isFalse);

    final List<TaxRateRow> allRates = await service.list(activeOnly: false);
    expect(
      allRates.any((TaxRateRow r) => r.id == added.id && r.isActive == 0),
      isTrue,
    );
  });

  test(
    'rejects duplicate percent among active rates and allows after disable',
    () async {
      await expectLater(
        service.add('Duplicate 18', 1800),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.key,
            'key',
            'errDuplicateTaxRate',
          ),
        ),
      );

      final TaxRateRow added = await service.add('GST 12%', 1200);
      await service.setActive(added.id, false);

      // Adding a fresh active 12% succeeds once the old 12% is inactive.
      final TaxRateRow replacement = await service.add('Special 12%', 1200);
      expect(replacement.isActive, 1);

      // Reactivating the first 12% is now blocked by duplicate active check.
      await expectLater(
        service.setActive(added.id, true),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.key,
            'key',
            'errDuplicateTaxRate',
          ),
        ),
      );
    },
  );

  test('last active tax rate cannot be disabled', () async {
    final List<TaxRateRow> seeded = await service.list(activeOnly: true);
    expect(seeded, hasLength(3));

    await service.setActive(seeded[0].id, false);
    await service.setActive(seeded[1].id, false);

    await expectLater(
      service.setActive(seeded[2].id, false),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errLastTaxRate',
        ),
      ),
    );
  });

  test('update edits name and percent and writes audit entry', () async {
    final TaxRateRow added = await service.add('Twelve', 1200);
    await service.update(added.id, 'GST Twelve', 1250);

    final TaxRateRow? updated = await repo.findById(added.id);
    expect(updated?.name, 'GST Twelve');
    expect(updated?.percentX100, 1250);

    final List<AuditLogRow> logs = await db.select(db.auditLog).get();
    expect(logs.any((AuditLogRow l) => l.action == 'tax_rate_updated'), isTrue);
  });

  test('User role cannot mutate tax rates', () async {
    Session.current = staffUser;
    await expectLater(
      service.add('GST 28%', 2800),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errNotAllowed',
        ),
      ),
    );
    await expectLater(
      service.setActive(1, false),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errNotAllowed',
        ),
      ),
    );
  });
}
