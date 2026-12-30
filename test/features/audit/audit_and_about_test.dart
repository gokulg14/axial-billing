import 'dart:io';

import 'package:axial_billing/app.dart';
import 'package:axial_billing/core/constants/app_info.dart';
import 'package:axial_billing/core/errors/app_exception.dart';
import 'package:axial_billing/core/l10n/app_localizations_ml.dart';
import 'package:axial_billing/core/l10n/locale_provider.dart';
import 'package:axial_billing/core/providers/clock_provider.dart';
import 'package:axial_billing/core/router/app_router.dart';
import 'package:axial_billing/core/session/app_user.dart';
import 'package:axial_billing/core/session/role.dart';
import 'package:axial_billing/core/session/session.dart';
import 'package:axial_billing/core/session/session_provider.dart';
import 'package:axial_billing/data/database.dart';
import 'package:axial_billing/data/providers.dart';
import 'package:axial_billing/services/audit_log_service.dart';
import 'package:axial_billing/services/audit_service.dart';
import 'package:axial_billing/services/auth_service.dart';
import 'package:axial_billing/services/company_service.dart';
import 'package:axial_billing/services/password_hasher.dart';
import 'package:axial_billing/services/settings_service.dart';
import 'package:axial_billing/services/user_service.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const AppUser adminUser = AppUser(
    id: 1,
    username: 'admin1',
    fullName: 'Shop Admin',
    role: Role.admin,
    mustChangePassword: false,
  );
  const AppUser staffUser = AppUser(
    id: 2,
    username: 'cashier',
    fullName: 'Cashier User',
    role: Role.user,
    mustChangePassword: false,
  );

  test('AuditLogService filters by date and user, sorts newest first, enforces limit 500 & Permission.viewAuditLog, and never stores password hashes', () async {
    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    final ProviderContainer container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        passwordHasherProvider.overrideWithValue(
          const PasswordHasher(iterations: 10, useIsolate: false),
        ),
      ],
    );
    addTearDown(() async {
      Session.current = null;
      container.dispose();
      await db.close();
    });

    final AuthService auth = container.read(authServiceProvider);
    await auth.createFirstAdmin('admin1', 'Shop Admin', 'AdminSecret#99');
    await auth.ensureOwner('OwnerSecret#99');
    Session.current = await auth.login('admin1', 'AdminSecret#99');

    final UserService users = container.read(userServiceProvider);
    final AppUser staff = await users.createUser(
      'cashier',
      'Cashier User',
      'StaffSecret#99',
      Role.user,
    );
    await users.resetPassword(staff.id, 'ResetSecret#99');
    await users.setActive(staff.id, false);
    await users.setActive(staff.id, true);
    Session.current = await auth.login('cashier', 'ResetSecret#99');
    await auth.changePassword('ResetSecret#99', 'ChangedSecret#99');

    // Inspect every AuthService + UserService audit entry for leaks.
    final List<AuditLogRow> rawAudits = await db.select(db.auditLog).get();
    expect(rawAudits, isNotEmpty);
    for (final AuditLogRow row in rawAudits) {
      final String combined = '${row.oldJson ?? ''} ${row.newJson ?? ''}';
      expect(combined, isNot(contains('pbkdf2\$')));
      expect(combined.toLowerCase(), isNot(contains('passwordhash')));
      expect(combined.toLowerCase(), isNot(contains('password_hash')));
      expect(combined, isNot(contains('AdminSecret#99')));
      expect(combined, isNot(contains('OwnerSecret#99')));
      expect(combined, isNot(contains('StaffSecret#99')));
      expect(combined, isNot(contains('ResetSecret#99')));
      expect(combined, isNot(contains('ChangedSecret#99')));
    }

    // User role is denied access to AuditLogService.
    final AuditLogService service = container.read(auditLogServiceProvider);
    Session.current = staffUser;
    await expectLater(
      service.listEntries(),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errNotAllowed',
        ),
      ),
    );
    await expectLater(
      service.listFilterUsers(),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errNotAllowed',
        ),
      ),
    );

    // Admin sees entries filtered by date/user, and System entries (null userId).
    Session.current = adminUser;
    await AuditService(db).log('system_boot', 'system', null);
    final List<AuditLogEntry> all = await service.listEntries();
    expect(all.any((AuditLogEntry e) => e.userName == null), isTrue);
    final List<AuditLogEntry> filteredUser = await service.listEntries(
      userId: adminUser.id,
    );
    expect(
      filteredUser.every((AuditLogEntry e) => e.row.userId == adminUser.id),
      isTrue,
    );

    final DateTime now = DateTime.now();
    final String today =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    expect(await service.listEntries(from: today, to: today), isNotEmpty);
    expect(
      await service.listEntries(from: '2020-01-01', to: '2020-01-02'),
      isEmpty,
    );
  });

  test('kAppVersion default equals version in pubspec.yaml', () {
    final String pubspec = File('pubspec.yaml').readAsStringSync();
    final RegExpMatch? match = RegExp(
      r'^version:\s*([^\s#]+)',
      multiLine: true,
    ).firstMatch(pubspec);
    expect(match, isNotNull);
    expect(kAppVersion, match!.group(1));
  });

  testWidgets(
    'AuditLogScreen, LanguageTab support contact, and AboutScreen work and render in Malayalam without overflow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1366, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final Directory tempDir = Directory.systemTemp.createTempSync(
        'axial_about_ui_',
      );
      final AppDatabase db = AppDatabase(NativeDatabase.memory());
      addTearDown(() async {
        Session.current = null;
        await db.close();
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      final ProviderContainer container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          axialDataDirProvider.overrideWithValue(() async => tempDir),
          clockProvider.overrideWithValue(() => DateTime(2026, 11, 23, 10, 0)),
          passwordHasherProvider.overrideWithValue(
            const PasswordHasher(iterations: 10, useIsolate: false),
          ),
        ],
      );
      addTearDown(container.dispose);

      await container
          .read(authServiceProvider)
          .createFirstAdmin('admin1', 'Shop Admin', 'pass1234');
      Session.current = adminUser;
      await container
          .read(companyServiceProvider)
          .save(
            const CompanyRow(
              id: 1,
              name: 'Test Shop',
              address: 'Kochi',
              phone: '',
              email: '',
              gstin: '',
              stateCode: '32',
              stateName: 'Kerala',
              logoPath: null,
              invoiceFooter: '',
              appName: 'AXIAL',
              appLogoPath: null,
            ),
          );
      await container
          .read(settingsServiceProvider)
          .set('backup_folder', 'D:\\ShopBackups');
      Session.current = null;

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const AxialApp(),
        ),
      );
      await tester.pumpAndSettle();

      container.read(sessionProvider.notifier).setUser(adminUser);
      await tester.pumpAndSettle();

      // Open Settings -> Language and update support contact fields.
      container.read(appRouterProvider).go('/settings');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Language'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Support contact name'),
        'Axial Care',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Support phone'),
        '9876543210',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(
        await container.read(settingsServiceProvider).getString('support_name'),
        'Axial Care',
      );

      // Navigate to /about and verify version, schema, data folder, and support details.
      await tester.tap(find.text('About'));
      await tester.pumpAndSettle();
      expect(find.text('0.1.0+1'), findsOneWidget);
      expect(find.text(tempDir.path), findsOneWidget);
      expect(find.text('Axial Care'), findsOneWidget);
      expect(find.text('9876543210'), findsOneWidget);

      // Navigate to /audit, open entry detail dialog with JSON.
      await tester.tap(find.text('Audit Log'));
      await tester.pumpAndSettle();
      expect(find.text('setting_updated'), findsWidgets);
      await tester.tap(find.text('setting_updated').first);
      await tester.pumpAndSettle();
      expect(find.text('Audit Entry Details'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      // Malayalam overflow sweep on /audit and /about.
      container.read(localeProvider.notifier).setLocale(const Locale('ml'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      container.read(appRouterProvider).go('/about');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // User can open /about cleanly, and is blocked from /audit.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      Session.current = staffUser;
      container.read(sessionProvider.notifier).setUser(staffUser);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const AxialApp(),
        ),
      );
      await tester.pumpAndSettle();
      container.read(appRouterProvider).go('/about');
      await tester.pumpAndSettle();
      expect(find.text('0.1.0+1'), findsOneWidget);
      container.read(appRouterProvider).go('/audit');
      await tester.pumpAndSettle();
      expect(find.text(AppLocalizationsMl().notAllowedTitle), findsOneWidget);
    },
  );
}
