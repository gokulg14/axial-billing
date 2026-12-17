import 'package:axial_billing/core/session/app_user.dart';
import 'package:axial_billing/core/session/role.dart';
import 'package:axial_billing/core/session/session.dart';
import 'package:axial_billing/data/database.dart';
import 'package:axial_billing/data/repositories/number_series_repository.dart';
import 'package:axial_billing/data/repositories/settings_repository.dart';
import 'package:axial_billing/services/audit_service.dart';
import 'package:axial_billing/services/number_series_service.dart';
import 'package:axial_billing/services/settings_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late NumberSeriesRepository seriesRepo;
  late SettingsRepository settingsRepo;
  late SettingsService settingsService;
  late NumberSeriesService service;

  const AppUser adminUser = AppUser(
    id: 1,
    username: 'admin',
    fullName: 'Admin',
    role: Role.admin,
    mustChangePassword: false,
  );

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    seriesRepo = NumberSeriesRepository(db);
    settingsRepo = SettingsRepository(db);
    settingsService = SettingsService(
      db,
      settingsRepo,
      AuditService(db, currentUserId: () => Session.current?.id),
    );
    service = NumberSeriesService(db, seriesRepo, settingsRepo);
    Session.current = adminUser;
  });

  tearDown(() async {
    Session.current = null;
    await db.close();
  });

  test(
    'next increments within FY, switches on April 1, and peek changes nothing',
    () async {
      expect(
        await service.peek('sales', DateTime(2026, 11, 23)),
        'INV/2026-27/0001',
      );
      expect(await db.select(db.numberSeries).get(), isEmpty);

      expect(
        await service.next('sales', DateTime(2026, 11, 23)),
        'INV/2026-27/0001',
      );
      expect(
        await service.peek('sales', DateTime(2026, 11, 23)),
        'INV/2026-27/0002',
      );
      expect(
        await service.next('sales', DateTime(2026, 11, 23)),
        'INV/2026-27/0002',
      );

      expect(
        await service.next('sales', DateTime(2027, 4, 1)),
        'INV/2027-28/0001',
      );

      expect(
        await service.next('purchase', DateTime(2026, 11, 23)),
        'PUR/2026-27/0001',
      );
    },
  );

  test(
    'prefix change applies from the next number only and updates stored prefix',
    () async {
      expect(
        await service.next('sales', DateTime(2026, 11, 23)),
        'INV/2026-27/0001',
      );

      await settingsService.set('sales_prefix', 'bill');
      expect(
        await service.peek('sales', DateTime(2026, 11, 23)),
        'BILL/2026-27/0002',
      );
      expect(
        await service.next('sales', DateTime(2026, 11, 23)),
        'BILL/2026-27/0002',
      );

      final NumberSeriesRow? row = await seriesRepo.findSeries(
        'sales',
        '2026-27',
      );
      expect(row?.prefix, 'BILL');
      expect(row?.nextNo, 3);
    },
  );

  test('numbers at 10000 and above expand cleanly beyond 4 digits', () async {
    await seriesRepo.insertSeries(
      docType: 'sales',
      prefix: 'INV',
      fyLabel: '2026-27',
      nextNo: 9999,
    );

    expect(
      await service.next('sales', DateTime(2026, 11, 23)),
      'INV/2026-27/9999',
    );
    expect(
      await service.next('sales', DateTime(2026, 11, 23)),
      'INV/2026-27/10000',
    );
  });

  test(
    'number taken inside an outer transaction that throws is not used up',
    () async {
      expect(
        await service.next('sales', DateTime(2026, 11, 23)),
        'INV/2026-27/0001',
      );

      await expectLater(
        db.transaction(() async {
          final String tentative = await service.next(
            'sales',
            DateTime(2026, 11, 23),
          );
          expect(tentative, 'INV/2026-27/0002');
          throw StateError('Simulated save failure');
        }),
        throwsStateError,
      );

      expect(
        await service.peek('sales', DateTime(2026, 11, 23)),
        'INV/2026-27/0002',
      );
      expect(
        await service.next('sales', DateTime(2026, 11, 23)),
        'INV/2026-27/0002',
      );
    },
  );
}
