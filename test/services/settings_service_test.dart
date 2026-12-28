import 'dart:convert';

import 'package:axial_billing/core/errors/app_exception.dart';
import 'package:axial_billing/core/l10n/locale_provider.dart';
import 'package:axial_billing/core/session/app_user.dart';
import 'package:axial_billing/core/session/role.dart';
import 'package:axial_billing/core/session/session.dart';
import 'package:axial_billing/data/database.dart';
import 'package:axial_billing/data/repositories/settings_repository.dart';
import 'package:axial_billing/services/audit_service.dart';
import 'package:axial_billing/services/settings_service.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late SettingsRepository repo;
  late AuditService audit;
  late SettingsService service;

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
    repo = SettingsRepository(db);
    audit = AuditService(db, currentUserId: () => Session.current?.id);
    service = SettingsService(db, repo, audit);
    Session.current = adminUser;
  });

  tearDown(() async {
    Session.current = null;
    await db.close();
  });

  test(
    'typed getters read seeded defaults and guard invalid numbers',
    () async {
      expect(await service.getString('sales_prefix'), 'INV');
      expect(await service.getBool('prices_include_tax'), isFalse);
      expect(await service.getBool('round_off'), isTrue);
      expect(await service.getInt('receipt_width_mm'), 80);
      expect(await service.getInt('idle_lock_minutes'), 0);

      await repo.upsert('idle_lock_minutes', 'not-a-number');
      await expectLater(
        service.getInt('idle_lock_minutes'),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.key,
            'key',
            'errInvalidSettingValue',
          ),
        ),
      );
    },
  );

  test('unknown setting key throws errUnknownSetting', () async {
    await expectLater(
      service.getString('non_existent_key'),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errUnknownSetting',
        ),
      ),
    );
    await expectLater(
      service.set('non_existent_key', '1'),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errUnknownSetting',
        ),
      ),
    );
  });

  test('set validates all setting types and normalizes prefixes', () async {
    await service.set('sales_prefix', ' ax-2026 ');
    expect(await service.getString('sales_prefix'), 'AX-2026');

    await service.set('prices_include_tax', '1');
    expect(await service.getBool('prices_include_tax'), isTrue);

    await service.set('discount_mode', 'amount');
    await service.set('receipt_width_mm', '58');
    await service.set('idle_lock_minutes', '240');
    await service.set('default_invoice_printer', 'HP LaserJet');
    await service.set('backup_folder', r'D:\AxialBackups');
    await service.set('support_name', 'Support Desk');
    await service.set('support_phone', '9876543210');

    await expectLater(
      service.set('prices_include_tax', 'yes'),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errInvalidSettingValue',
        ),
      ),
    );
    await expectLater(
      service.set('discount_mode', 'flat'),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errInvalidSettingValue',
        ),
      ),
    );
    await expectLater(
      service.set('receipt_width_mm', '72'),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errInvalidSettingValue',
        ),
      ),
    );
    await expectLater(
      service.set('sales_prefix', 'TOO_LONG_PREFIX'),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errInvalidPrefix',
        ),
      ),
    );
    await expectLater(
      service.set('purchase_prefix', 'INV/1'),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errInvalidPrefix',
        ),
      ),
    );
    await expectLater(
      service.set('idle_lock_minutes', '241'),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errInvalidSettingValue',
        ),
      ),
    );
    await expectLater(
      service.set('default_invoice_printer', 'A' * 201),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errInvalidSettingValue',
        ),
      ),
    );
    await expectLater(
      service.set('backup_folder', 'B' * 201),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errInvalidSettingValue',
        ),
      ),
    );
    await expectLater(
      service.set('support_name', 'C' * 101),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errInvalidSettingValue',
        ),
      ),
    );
    await expectLater(
      service.set('support_phone', '1' * 21),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errInvalidSettingValue',
        ),
      ),
    );
  });

  test(
    'User role cannot call set(...) and Admin set writes audit entry',
    () async {
      Session.current = staffUser;
      await expectLater(
        service.set('round_off', '0'),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.key,
            'key',
            'errNotAllowed',
          ),
        ),
      );

      Session.current = adminUser;
      await service.set('round_off', '0');

      final List<AuditLogRow> logs =
          await (db.select(db.auditLog)
                ..orderBy(<OrderingTerm Function($AuditLogTable)>[
                  ($AuditLogTable t) => OrderingTerm.desc(t.id),
                ]))
              .get();
      expect(logs, isNotEmpty);
      expect(logs.first.action, 'setting_updated');
      expect(logs.first.entity, 'settings');
      expect(jsonDecode(logs.first.oldJson!), <String, Object?>{
        'key': 'round_off',
        'value': '1',
      });
      expect(jsonDecode(logs.first.newJson!), <String, Object?>{
        'key': 'round_off',
        'value': '0',
      });
    },
  );

  test('User role can call setLanguage with audit log and loadSavedLocale reads it', () async {
    expect(await loadSavedLocale(db), const Locale('en'));

    Session.current = staffUser;
    await service.setLanguage('ml');

    expect(await service.getString('language'), 'ml');
    expect(await loadSavedLocale(db), const Locale('ml'));

    final List<AuditLogRow> logs = await db.select(db.auditLog).get();
    expect(logs, hasLength(1));
    expect(jsonDecode(logs.first.newJson!), <String, Object?>{
      'key': 'language',
      'value': 'ml',
    });
  });

  test('watchAll streams live setting updates', () async {
    final Future<Map<String, String>> nextEmission = service
        .watchAll()
        .firstWhere((Map<String, String> m) => m['sales_prefix'] == 'BILL');
    await service.set('sales_prefix', 'bill');
    final Map<String, String> updated = await nextEmission;
    expect(updated['sales_prefix'], 'BILL');
  });

  test('validates print_after_save_type, invoice_language, and M8 label settings ranges and decimals', () async {
    await service.set('print_after_save_type', 'receipt');
    await service.set('print_after_save_type', 'a4');
    await service.set('invoice_language', 'ml');
    await service.set('invoice_language', 'en');
    await service.set('label_columns', '10');
    await service.set('label_rows', '20');
    await service.set('label_width_mm', '20');
    await service.set('label_height_mm', '10.5');
    await service.set('label_margin_top_mm', '4.5');
    await service.set('label_gap_x_mm', '50');

    for (final (String key, String bad) in <(String, String)>[
      ('print_after_save_type', 'thermal'),
      ('print_after_save_type', 'none'),
      ('invoice_language', 'hi'),
      ('receipt_width_mm', '72'),
    ]) {
      await expectLater(
        service.set(key, bad),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.key,
            'key',
            'errInvalidSettingValue',
          ),
        ),
      );
    }

    for (final (String key, String bad) in <(String, String)>[
      ('label_columns', '0'),
      ('label_columns', '11'),
      ('label_rows', '0'),
      ('label_rows', '21'),
      ('label_width_mm', '19.9'),
      ('label_width_mm', '210.1'),
      ('label_width_mm', '70.12'),
      ('label_height_mm', '9.9'),
      ('label_height_mm', '297.1'),
      ('label_margin_top_mm', '-1'),
      ('label_margin_left_mm', '50.1'),
      ('label_gap_x_mm', '4.55'),
      ('label_gap_y_mm', '51'),
    ]) {
      await expectLater(
        service.set(key, bad),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.key,
            'key',
            'errInvalidLabelSetting',
          ),
        ),
      );
    }
  });
}
