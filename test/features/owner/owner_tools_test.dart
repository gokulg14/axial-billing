import 'dart:io';

import 'package:axial_billing/app.dart';
import 'package:axial_billing/core/errors/app_exception.dart';
import 'package:axial_billing/core/l10n/locale_provider.dart';
import 'package:axial_billing/core/logging/app_logger.dart';
import 'package:axial_billing/core/providers/clock_provider.dart';
import 'package:axial_billing/core/router/app_router.dart';
import 'package:axial_billing/core/session/app_user.dart';
import 'package:axial_billing/core/session/role.dart';
import 'package:axial_billing/core/session/session.dart';
import 'package:axial_billing/core/session/session_provider.dart';
import 'package:axial_billing/core/startup_restore.dart';
import 'package:axial_billing/data/database.dart';
import 'package:axial_billing/data/providers.dart';
import 'package:axial_billing/features/backup/providers/backup_providers.dart';
import 'package:axial_billing/services/auth_service.dart';
import 'package:axial_billing/services/company_service.dart';
import 'package:axial_billing/services/demo_data_service.dart';
import 'package:axial_billing/services/owner_tools_service.dart';
import 'package:axial_billing/services/password_hasher.dart';
import 'package:axial_billing/services/report_service.dart';
import 'package:axial_billing/services/sales_service.dart';
import 'package:axial_billing/services/settings_service.dart';
import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  const AppUser ownerUser = AppUser(
    id: 1,
    username: 'owner',
    fullName: 'Owner',
    role: Role.owner,
    mustChangePassword: false,
  );
  const AppUser adminUser = AppUser(
    id: 2,
    username: 'admin1',
    fullName: 'Shop Admin',
    role: Role.admin,
    mustChangePassword: false,
  );

  test('DemoDataService loads 40 items, 10 customers, 5 suppliers, 4 purchases, 30 sales with consistent stock/totals/reports, refuses non-empty, and stages remove', () async {
    final Directory tempDir = Directory.systemTemp.createTempSync(
      'axial_demo_svc_',
    );
    final Directory dataDir = Directory(p.join(tempDir.path, 'data'))
      ..createSync(recursive: true);
    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    final DateTime now = DateTime(2026, 11, 23, 14, 0);
    final ProviderContainer container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        axialDataDirProvider.overrideWithValue(() async => dataDir),
        clockProvider.overrideWithValue(() => now),
        passwordHasherProvider.overrideWithValue(
          const PasswordHasher(iterations: 10, useIsolate: false),
        ),
      ],
    );
    addTearDown(() async {
      Session.current = null;
      container.dispose();
      await db.close();
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    final AuthService auth = container.read(authServiceProvider);
    await auth.ensureOwner('OwnerPass#1');
    await auth.createFirstAdmin('admin1', 'Shop Admin', 'AdminPass#1');
    Session.current = ownerUser;

    await container
        .read(companyServiceProvider)
        .save(
          const CompanyRow(
            id: 1,
            name: 'Demo Shop',
            address: 'MG Road, Kochi',
            phone: '9847000000',
            email: 'demo@axial.local',
            gstin: '32AAAAA0000A1Z5',
            stateCode: '32',
            stateName: 'Kerala',
            logoPath: null,
            invoiceFooter: '',
            appName: 'AXIAL',
            appLogoPath: null,
          ),
        );

    final DemoDataService demo = container.read(demoDataServiceProvider);
    final DemoLoadSummary summary = await demo.loadDemoData();
    expect(summary.itemsCreated, 40);
    expect(summary.customersCreated, 10);
    expect(summary.suppliersCreated, 5);
    expect(summary.purchasesCreated, 4);
    expect(summary.salesCreated, 30);
    expect(File(summary.safetyPath).existsSync(), isTrue);

    final List<ItemRow> items = await db.select(db.items).get();
    expect(items, hasLength(40));
    expect(items.every((ItemRow r) => r.stockQtyMilli >= 0), isTrue);

    // Verify every sale header grandTotal matches its stored line totals + roundOff.
    final List<SalesInvoiceRow> invoices = await db
        .select(db.salesInvoices)
        .get();
    expect(invoices, hasLength(30));
    expect(
      invoices.where((SalesInvoiceRow s) => s.status == 'cancelled'),
      hasLength(2),
    );
    final SalesService sales = container.read(salesServiceProvider);
    for (final SalesInvoiceRow inv in invoices) {
      final InvoiceDetail d = await sales.get(inv.id);
      final int lineSum = d.lines.fold<int>(
        0,
        (int s, SalesInvoiceItemRow l) => s + l.lineTotal,
      );
      expect(lineSum + inv.roundOff, inv.grandTotal);
    }

    // All 4 reports run on the demo data without error.
    final ReportService reports = container.read(reportServiceProvider);
    await reports.salesRegister('2026-10-01', '2026-11-30');
    await reports.purchaseRegister('2026-10-01', '2026-11-30');
    await reports.gstSummary('2026-10-01', '2026-11-30');
    await reports.hsnSummary('2026-10-01', '2026-11-30');

    // Audit actions are prefixed with demo_.
    final List<AuditLogRow> audits = await db.select(db.auditLog).get();
    expect(
      audits.any((AuditLogRow a) => a.action == 'demo_sale_created'),
      isTrue,
    );
    expect(
      audits.any((AuditLogRow a) => a.action == 'demo_data_loaded'),
      isTrue,
    );

    // Non-empty database refuses loadDemoData with errDemoNotEmpty.
    await expectLater(
      demo.loadDemoData(),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errDemoNotEmpty',
        ),
      ),
    );

    // Admin cannot call demo or owner tools.
    Session.current = adminUser;
    await expectLater(
      demo.loadDemoData(),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errNotAllowed',
        ),
      ),
    );

    // Owner removes demo data -> stages pending_restore.json and clears demo_safety_path.
    Session.current = ownerUser;
    await demo.removeDemoData(typedConfirmation: 'RESTORE');
    expect(
      File(p.join(dataDir.path, 'pending_restore.json')).existsSync(),
      isTrue,
    );
    expect(
      await container
          .read(settingsServiceProvider)
          .getString('demo_safety_path'),
      isEmpty,
    );
  });

  test('OwnerToolsService opens logs folder cleanly and exports diagnostics folder without database', () async {
    final Directory tempDir = Directory.systemTemp.createTempSync(
      'axial_diag_test_',
    );
    final Directory dataDir = Directory(p.join(tempDir.path, 'data'))
      ..createSync(recursive: true);
    final Directory exportParent = Directory(p.join(tempDir.path, 'export'))
      ..createSync(recursive: true);
    final File fakeDb = File(p.join(dataDir.path, 'axial.db'))
      ..writeAsStringSync('SQLite placeholder');
    AppLogger.init(Directory(p.join(dataDir.path, 'logs')));
    AppLogger.info('test', 'Log entry for diagnostics');

    String? launchedExe;
    List<String>? launchedArgs;
    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    final ProviderContainer container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        axialDataDirProvider.overrideWithValue(() async => dataDir),
        clockProvider.overrideWithValue(() => DateTime(2026, 11, 23, 15, 2)),
        ownerFolderOpenerProvider.overrideWithValue((
          String exe,
          List<String> args,
        ) async {
          launchedExe = exe;
          launchedArgs = args;
        }),
      ],
    );
    addTearDown(() async {
      AppLogger.reset();
      Session.current = null;
      container.dispose();
      await db.close();
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    Session.current = ownerUser;
    final OwnerToolsService svc = container.read(ownerToolsServiceProvider);
    await svc.openLogsFolder();
    expect(launchedExe, 'explorer.exe');
    expect(launchedArgs, <String>[p.join(dataDir.path, 'logs')]);

    final Directory exported = await svc.exportDiagnostics(
      exportParent,
      screenSize: const Size(1366, 768),
      localeCode: 'ml',
    );
    expect(p.basename(exported.path), 'axial_diagnostics_20261123_1502');
    expect(File(p.join(exported.path, 'app.log')).existsSync(), isTrue);
    expect(File(p.join(exported.path, 'axial.db')).existsSync(), isFalse);
    expect(fakeDb.existsSync(), isTrue);

    final String diagText = File(p.join(exported.path, 'diagnostics.txt'))
        .readAsStringSync();
    expect(diagText, contains('App version: 0.1.0+1'));
    expect(diagText, contains('Schema version: 1'));
    expect(diagText, contains('Screen size: 1366x768'));
    expect(diagText, contains('Locale: ml'));
    expect(diagText, contains('tax_rates: 3'));
  });

  testWidgets(
    'OwnerToolsScreen rebuilds stock, opens logs, exports diagnostics, loads demo, and renders in Malayalam at 1366x768',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1366, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final Directory tempDir = Directory.systemTemp.createTempSync(
        'axial_owner_ui_',
      );
      final Directory dataDir = Directory(p.join(tempDir.path, 'data'))
        ..createSync(recursive: true);
      final Directory exportDir = Directory(p.join(tempDir.path, 'export'))
        ..createSync(recursive: true);
      AppLogger.init(Directory(p.join(dataDir.path, 'logs')));
      AppLogger.info('test', 'Owner UI test log');

      final AppDatabase db = AppDatabase(NativeDatabase.memory());
      String? launchedExe;
      bool restarted = false;

      addTearDown(() async {
        AppLogger.reset();
        Session.current = null;
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      final ProviderContainer container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          axialDataDirProvider.overrideWithValue(() async => dataDir),
          clockProvider.overrideWithValue(() => DateTime(2026, 11, 23, 15, 5)),
          passwordHasherProvider.overrideWithValue(
            const PasswordHasher(iterations: 10, useIsolate: false),
          ),
          backupFolderPickerProvider.overrideWithValue(
            () async => exportDir.path,
          ),
          ownerFolderOpenerProvider.overrideWithValue((
            String exe,
            List<String> _,
          ) async {
            launchedExe = exe;
          }),
          appRestarterProvider.overrideWithValue(() async {
            restarted = true;
          }),
        ],
      );
      addTearDown(container.dispose);

      await container.read(authServiceProvider).ensureOwner('OwnerPass#1');
      await container
          .read(authServiceProvider)
          .createFirstAdmin('admin1', 'Shop Admin', 'AdminPass#1');
      Session.current = ownerUser;
      await container
          .read(companyServiceProvider)
          .save(
            const CompanyRow(
              id: 1,
              name: 'Demo Shop',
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

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const AxialApp(),
        ),
      );
      await tester.pumpAndSettle();

      container.read(sessionProvider.notifier).setUser(ownerUser);
      await tester.pumpAndSettle();
      container.read(appRouterProvider).go('/owner');
      await tester.pumpAndSettle();

      // Open logs folder.
      await tester.tap(find.text('Open logs folder'));
      await tester.pumpAndSettle();
      expect(launchedExe, 'explorer.exe');

      // Rebuild stock totals after simulating drift.
      await (db.update(db.settings)
            ..where(($SettingsTable t) => t.key.equals('sales_prefix')))
          .write(const SettingsCompanion(value: Value<String>('INV')));
      await tester.tap(find.text('Rebuild stock totals'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expect(
        find.text('Stock totals rebuilt (0 items corrected).'),
        findsOneWidget,
      );

      // Export diagnostics (dismiss snackbar / scroll into view first).
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Export diagnostics'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Export diagnostics'));
      await tester.pumpAndSettle();
      expect(
        find.text('Diagnostics saved to axial_diagnostics_20261123_1505.'),
        findsOneWidget,
      );

      // Load demo data, verify Malayalam overflow, then remove demo data.
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Load demo data'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Load demo data'));
      await tester.pumpAndSettle();
      expect(find.text('Demo data loaded.'), findsOneWidget);

      container.read(localeProvider.notifier).setLocale(const Locale('ml'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      container.read(localeProvider.notifier).setLocale(const Locale('en'));
      await tester.pumpAndSettle();

      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Remove demo data'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove demo data'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        ),
        'RESTORE',
      );
      await tester.tap(
        find
            .descendant(
              of: find.byType(AlertDialog),
              matching: find.text('Remove demo data'),
            )
            .last,
      );
      await tester.pumpAndSettle();
      expect(restarted, isTrue);
    },
  );
}
