import 'dart:io';

import 'package:axial_billing/app.dart';
import 'package:axial_billing/core/l10n/locale_provider.dart';
import 'package:axial_billing/core/providers/clock_provider.dart';
import 'package:axial_billing/core/router/app_router.dart';
import 'package:axial_billing/core/session/app_user.dart';
import 'package:axial_billing/core/session/role.dart';
import 'package:axial_billing/core/session/session.dart';
import 'package:axial_billing/core/session/session_provider.dart';
import 'package:axial_billing/core/startup_restore.dart';
import 'package:axial_billing/data/database.dart';
import 'package:axial_billing/data/providers.dart';
import 'package:axial_billing/data/repositories/backup_repository.dart';
import 'package:axial_billing/features/backup/providers/backup_providers.dart';
import 'package:axial_billing/services/audit_service.dart';
import 'package:axial_billing/services/auth_service.dart';
import 'package:axial_billing/services/backup_service.dart';
import 'package:axial_billing/services/company_service.dart';
import 'package:axial_billing/services/password_hasher.dart';
import 'package:axial_billing/services/settings_service.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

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
    fullName: 'Cashier',
    role: Role.user,
    mustChangePassword: false,
  );

  Future<
    ({
      ProviderContainer container,
      AppDatabase db,
      Directory tempDir,
      Directory dataDir,
      bool Function() didRestart,
      void Function(String? path) setPickedFile,
    })
  >
  pumpAppRoute(
    WidgetTester tester, {
    required AppUser actor,
    required String route,
    DateTime? clock,
    Locale locale = const Locale('en'),
    bool reopenDbOnTearDown = true,
  }) async {
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final Directory tempDir = Directory.systemTemp.createTempSync(
      'axial_backup_ui_',
    );
    final Directory dataDir = Directory(p.join(tempDir.path, 'data'))
      ..createSync(recursive: true);
    final Directory destDir = Directory(p.join(tempDir.path, 'dest'))
      ..createSync(recursive: true);

    final DateTime now = clock ?? DateTime(2026, 11, 23, 14, 5, 0);
    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    bool dbClosedByApp = false;
    bool restartedFlag = false;
    String? pickedBackupPath;

    addTearDown(() async {
      Session.current = null;
      if (!dbClosedByApp && reopenDbOnTearDown) {
        await db.close();
      }
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    final ProviderContainer container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => now),
        axialDataDirProvider.overrideWithValue(() async => dataDir),
        passwordHasherProvider.overrideWithValue(
          const PasswordHasher(iterations: 10, useIsolate: false),
        ),
        backupFolderPickerProvider.overrideWithValue(() async => destDir.path),
        backupFilePickerProvider.overrideWithValue(
          () async => pickedBackupPath,
        ),
        appRestarterProvider.overrideWithValue(() async {
          dbClosedByApp = true;
          restartedFlag = true;
        }),
        backupServiceProvider.overrideWith(
          (Ref ref) => BackupService(
            ref.watch(appDatabaseProvider),
            ref.watch(settingsServiceProvider),
            ref.watch(auditServiceProvider),
            repo: ref.watch(backupRepositoryProvider),
            clock: ref.watch(clockProvider),
            dataDir: ref.watch(axialDataDirProvider),
            driveExists: (String d) => d == 'E:\\',
          ),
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
    Session.current = null;

    container.read(localeProvider.notifier).setLocale(locale);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const AxialApp()),
    );
    await tester.pumpAndSettle();

    container.read(sessionProvider.notifier).setUser(actor);
    await tester.pumpAndSettle();
    container.read(appRouterProvider).go(route);
    await tester.pumpAndSettle();

    return (
      container: container,
      db: db,
      tempDir: tempDir,
      dataDir: dataDir,
      didRestart: () => restartedFlag,
      setPickedFile: (String? path) => pickedBackupPath = path,
    );
  }

  testWidgets(
    'BackupScreen shows No backup yet, drive chips, creates backup, validates bad restore file, and stages valid RESTORE with restart',
    (WidgetTester tester) async {
      final env = await pumpAppRoute(
        tester,
        actor: adminUser,
        route: '/backup',
        reopenDbOnTearDown: false,
      );
      expect(tester.takeException(), isNull);
      expect(find.text('No backup yet'), findsOneWidget);
      expect(find.text('E:\\'), findsOneWidget);

      // Click Back up now -> opens folder picker once -> creates .db backup & logs history.
      await tester.tap(find.text('Back up now'));
      await tester.pumpAndSettle();
      final File createdBackup = File(
        p.join(env.tempDir.path, 'dest', 'axial_20261123_1405.db'),
      );
      expect(createdBackup.existsSync(), isTrue);
      expect(find.textContaining('axial_20261123_1405.db'), findsWidgets);
      expect(find.text('OK'), findsOneWidget);

      // Picking a non-SQLite file shows error toast and does not open confirmation dialog.
      final File invalidFile = File(p.join(env.tempDir.path, 'bad.db'));
      invalidFile.writeAsStringSync('not sqlite');
      env.setPickedFile(invalidFile.path);
      await tester.tap(find.text('Restore from file'));
      await tester.pumpAndSettle();
      expect(
        find.text('This file is not a valid AXIAL backup.'),
        findsOneWidget,
      );
      expect(find.text('Restore Backup?'), findsNothing);

      // Picking the valid backup opens dialog showing details and rejects lowercase confirmation.
      env.setPickedFile(createdBackup.path);
      await tester.tap(find.text('Restore from file'));
      await tester.pumpAndSettle();
      expect(find.text('Restore Backup?'), findsOneWidget);
      expect(find.text('axial_20261123_1405.db'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'restore');
      await tester.tap(find.text('Restore & Restart'));
      await tester.pumpAndSettle();
      expect(find.text('Type RESTORE in capitals to confirm.'), findsOneWidget);

      // Typing RESTORE stages marker and triggers restart.
      await tester.enterText(find.byType(TextField), 'RESTORE');
      await tester.tap(find.text('Restore & Restart'));
      await tester.pumpAndSettle();
      expect(
        File(p.join(env.dataDir.path, 'pending_restore.json')).existsSync(),
        isTrue,
      );
      expect(env.didRestart(), isTrue);
    },
  );

  testWidgets(
    'Dashboard shows backup reminder for missing or >7d backups for Admin, hides when recent or User, and navigates to /backup',
    (WidgetTester tester) async {
      final DateTime now = DateTime(2026, 11, 23, 10, 0);
      final env = await pumpAppRoute(
        tester,
        actor: adminUser,
        route: '/dashboard',
        clock: now,
      );
      expect(
        find.text(
          'No backup has been taken yet. Back up your shop data regularly.',
        ),
        findsOneWidget,
      );

      // 8-day-old backup shows day-count reminder.
      await env.container
          .read(backupRepositoryProvider)
          .insertLog(
            path: 'D:\\axial_old.db',
            backupType: 'manual',
            status: 'ok',
            createdAt: '2026-11-15T09:00:00',
          );
      env.container.invalidate(lastBackupProvider);
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Last backup was 8 days ago. Back up your shop data regularly.',
        ),
        findsOneWidget,
      );

      // Clicking reminder button opens /backup.
      await tester.tap(find.text('Back up now'));
      await tester.pumpAndSettle();
      expect(find.text('Backup & Restore'), findsOneWidget);

      // Recent backup (2 days ago) hides reminder on dashboard.
      await env.container
          .read(backupRepositoryProvider)
          .insertLog(
            path: 'D:\\axial_recent.db',
            backupType: 'manual',
            status: 'ok',
            createdAt: '2026-11-21T09:00:00',
          );
      env.container.read(appRouterProvider).go('/dashboard');
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Back up your shop data regularly.'),
        findsNothing,
      );

      // Unmount first app before pumping a second container for staffUser.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();

      // User role never sees backup reminder.
      await pumpAppRoute(
        tester,
        actor: staffUser,
        route: '/dashboard',
        clock: now,
      );
      expect(
        find.textContaining('Back up your shop data regularly.'),
        findsNothing,
      );
    },
  );

  testWidgets('BackupScreen has zero overflow in Malayalam at 1366x768', (
    WidgetTester tester,
  ) async {
    await pumpAppRoute(
      tester,
      actor: adminUser,
      route: '/backup',
      locale: const Locale('ml'),
    );
    expect(tester.takeException(), isNull);
  });
}
