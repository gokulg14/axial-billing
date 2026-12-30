import 'dart:async';
import 'dart:io';

import 'package:axial_billing/app.dart';
import 'package:axial_billing/core/l10n/locale_provider.dart';
import 'package:axial_billing/core/providers/clock_provider.dart';
import 'package:axial_billing/core/router/app_router.dart';
import 'package:axial_billing/core/session/app_user.dart';
import 'package:axial_billing/core/session/role.dart';
import 'package:axial_billing/core/session/session.dart';
import 'package:axial_billing/core/session/session_provider.dart';
import 'package:axial_billing/data/database.dart';
import 'package:axial_billing/data/providers.dart';
import 'package:axial_billing/features/reports/providers/report_providers.dart';
import 'package:axial_billing/services/auth_service.dart';
import 'package:axial_billing/services/company_service.dart';
import 'package:axial_billing/services/item_service.dart';
import 'package:axial_billing/services/party_service.dart';
import 'package:axial_billing/services/password_hasher.dart';
import 'package:axial_billing/services/print/printer_gateway.dart';
import 'package:axial_billing/services/purchase_service.dart';
import 'package:axial_billing/services/report_export_service.dart';
import 'package:axial_billing/services/report_service.dart';
import 'package:axial_billing/services/sales_service.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_printer_gateway.dart';

class _DelayedReportService extends ReportService {
  _DelayedReportService(super.db, this._completer);

  final Completer<ReportTable> _completer;

  @override
  Future<ReportTable> salesRegister(String from, String to) =>
      _completer.future;
}

class _FakeReportExportService extends ReportExportService {
  String? lastExportedType;

  @override
  Future<File?> exportCsv(
    ReportTable table,
    String from,
    String to, {
    ReportSavePathPicker? pickPath,
  }) async {
    lastExportedType = 'csv';
    return File('${table.id.replaceAll('-', '_')}_${from}_to_$to.csv');
  }

  @override
  Future<File?> exportPdf(
    ReportTable table,
    CompanyRow? company,
    String from,
    String to, {
    ReportSavePathPicker? pickPath,
  }) async {
    lastExportedType = 'pdf';
    return File('${table.id.replaceAll('-', '_')}_${from}_to_$to.pdf');
  }
}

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

  Future<ProviderContainer> pumpReportsApp(
    WidgetTester tester, {
    required AppUser actor,
    String initialRoute = '/reports',
    Locale locale = const Locale('en'),
    ReportService Function(AppDatabase db)? buildReportService,
    ReportExportService? customExportService,
    Completer<void>? afterSeed,
  }) async {
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    DateTime currentClock = DateTime(2026, 11, 23, 10, 0);
    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    addTearDown(() async {
      Session.current = null;
      await db.close();
    });

    final ProviderContainer container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => currentClock),
        passwordHasherProvider.overrideWithValue(
          const PasswordHasher(iterations: 10, useIsolate: false),
        ),
        if (buildReportService != null)
          reportServiceProvider.overrideWithValue(buildReportService(db)),
        if (customExportService != null)
          reportExportServiceProvider.overrideWithValue(customExportService),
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
            gstin: '32AAAAA0000A1Z5',
            stateCode: '32',
            stateName: 'Kerala',
            logoPath: null,
            invoiceFooter: '',
            appName: 'AXIAL',
            appLogoPath: null,
          ),
        );

    final ItemRow itemA = await container
        .read(itemServiceProvider)
        .create(
          const ItemInput(
            name: 'T-A',
            code: 'TA',
            hsn: '1234',
            unit: 'Nos',
            purchasePrice: 5000,
            sellingPrice: 10000,
            mrp: 10000,
            taxRateId: 3, // 18%
            openingStockMilli: 10000,
          ),
        );
    final PartyService parties = container.read(partyServiceProvider);
    final PartyRow sup = await parties.create(
      const PartyInput(
        type: 'supplier',
        name: 'Kerala Supplies',
        stateCode: '32',
        gstin: '32BBBBB1111B1Z6',
      ),
    );
    final PartyRow cust1 = await parties.create(
      const PartyInput(type: 'customer', name: 'Ravi', stateCode: '32'),
    );
    final PartyRow cust2 = await parties.create(
      const PartyInput(
        type: 'customer',
        name: 'Meera Traders',
        stateCode: '33',
        gstin: '33AAAAA0000A1Z5',
      ),
    );

    currentClock = DateTime(2026, 11, 2, 10, 0);
    await container
        .read(purchaseServiceProvider)
        .create(
          PurchaseDraft(
            date: currentClock,
            supplierId: sup.id,
            supplierInvoiceNo: 'P-101',
            lines: <PurchaseLineInput>[
              PurchaseLineInput(itemId: itemA.id, qtyMilli: 5000, rate: 5000),
            ],
            updateItemPrices: false,
          ),
        );
    currentClock = DateTime(2026, 11, 10, 10, 0);
    await container
        .read(salesServiceProvider)
        .create(
          SalesDraft(
            date: currentClock,
            partyId: cust1.id,
            lines: <SalesLineInput>[
              SalesLineInput(itemId: itemA.id, qtyMilli: 2000, rate: 10000),
            ],
            paymentMode: 'cash',
          ),
        );
    currentClock = DateTime(2026, 11, 15, 10, 0);
    await container
        .read(salesServiceProvider)
        .create(
          SalesDraft(
            date: currentClock,
            partyId: cust2.id,
            lines: <SalesLineInput>[
              SalesLineInput(itemId: itemA.id, qtyMilli: 1000, rate: 10000),
            ],
            paymentMode: 'upi',
          ),
        );
    currentClock = DateTime(2026, 11, 23, 10, 0);

    Session.current = null;
    container.read(localeProvider.notifier).setLocale(locale);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const AxialApp()),
    );
    await tester.pumpAndSettle();

    container.read(sessionProvider.notifier).setUser(actor);
    await tester.pumpAndSettle();
    container.read(appRouterProvider).go(initialRoute);
    if (buildReportService == null) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
      await tester.pump();
    }
    return container;
  }

  testWidgets(
    'Admin sees 4 hub cards, Sales Register renders fixture & totals, quick range reloads, empty state and CSV export toast work',
    (WidgetTester tester) async {
      final _FakeReportExportService exporter = _FakeReportExportService();

      final ProviderContainer container = await pumpReportsApp(
        tester,
        actor: adminUser,
        customExportService: exporter,
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Sales Register'), findsOneWidget);
      expect(find.text('Purchase Register'), findsOneWidget);
      expect(find.text('GST Summary'), findsOneWidget);
      expect(find.text('HSN Summary'), findsOneWidget);

      await tester.tap(find.text('Sales Register'));
      await tester.pumpAndSettle();
      expect(find.text('INV/2026-27/0001'), findsOneWidget);
      expect(find.text('INV/2026-27/0002'), findsOneWidget);
      expect(find.text('300.00'), findsOneWidget);
      expect(find.text('354.00'), findsOneWidget);

      // Export CSV enabled & shows toast with filename.
      await tester.tap(find.text('Export CSV'));
      await tester.pumpAndSettle();
      expect(exporter.lastExportedType, 'csv');
      expect(
        find.text('Exported sales_register_2026-11-01_to_2026-11-30.csv.'),
        findsOneWidget,
      );

      // Quick range Today (2026-11-23) has no invoices -> shows empty state and updates date inputs.
      await tester.tap(find.text('Today'));
      await tester.pumpAndSettle();
      expect(
        find.text('No records found for this date range.'),
        findsOneWidget,
      );

      // Last month also loads empty range cleanly; This financial year brings back both rows.
      await tester.tap(find.text('Last month'));
      await tester.pumpAndSettle();
      expect(
        find.text('No records found for this date range.'),
        findsOneWidget,
      );

      await tester.tap(find.text('This financial year'));
      await tester.pumpAndSettle();
      expect(find.text('INV/2026-27/0001'), findsOneWidget);

      // Clean check of other 3 report routes in English.
      for (final String r in <String>[
        '/reports/purchase-register',
        '/reports/gst-summary',
        '/reports/hsn-summary',
      ]) {
        container.read(appRouterProvider).go(r);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      expect(find.text('1234'), findsOneWidget);
    },
  );

  testWidgets('Export buttons are disabled while report table is loading', (
    WidgetTester tester,
  ) async {
    final Completer<ReportTable> completer = Completer<ReportTable>();

    await pumpReportsApp(
      tester,
      actor: adminUser,
      initialRoute: '/reports/sales-register',
      buildReportService: (AppDatabase db) =>
          _DelayedReportService(db, completer),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    final Finder pdfBtn = find.ancestor(
      of: find.text('Export PDF'),
      matching: find.bySubtype<ButtonStyleButton>(),
    );
    final Finder csvBtn = find.ancestor(
      of: find.text('Export CSV'),
      matching: find.bySubtype<ButtonStyleButton>(),
    );
    expect(tester.widget<ButtonStyleButton>(pdfBtn).onPressed, isNull);
    expect(tester.widget<ButtonStyleButton>(csvBtn).onPressed, isNull);

    completer.complete(
      const ReportTable(
        id: 'sales-register',
        title: 'Sales Register',
        titleKey: 'reportsSalesRegister',
        columns: kSalesRegisterColumns,
        rows: <List<Object?>>[],
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.widget<ButtonStyleButton>(pdfBtn).onPressed, isNotNull);
    expect(tester.widget<ButtonStyleButton>(csvBtn).onPressed, isNotNull);
  });

  testWidgets(
    'User role sees 1 hub card (Sales Register) and is blocked from /reports/gst-summary',
    (WidgetTester tester) async {
      final ProviderContainer container = await pumpReportsApp(
        tester,
        actor: staffUser,
        initialRoute: '/reports',
      );
      expect(find.text('Sales Register'), findsOneWidget);
      expect(find.text('Purchase Register'), findsNothing);
      expect(find.text('GST Summary'), findsNothing);
      expect(find.text('HSN Summary'), findsNothing);

      container.read(appRouterProvider).go('/reports/gst-summary');
      await tester.pumpAndSettle();
      expect(find.text('Not Allowed'), findsOneWidget);
    },
  );

  testWidgets(
    'Reports hub and all 4 report screens have zero overflow in Malayalam at 1366x768',
    (WidgetTester tester) async {
      final ProviderContainer container = await pumpReportsApp(
        tester,
        actor: adminUser,
        initialRoute: '/reports',
        locale: const Locale('ml'),
      );
      expect(tester.takeException(), isNull);

      for (final ReportDescriptor d in kReportDescriptors) {
        container.read(appRouterProvider).go('/reports/${d.id}');
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'ReportScreen shows errTooManyRowsForPdf error toast when exporting >5000 rows to PDF',
    (WidgetTester tester) async {
      final ReportTable hugeTable = ReportTable(
        id: 'sales-register',
        title: 'Sales Register',
        titleKey: 'reportsSalesRegister',
        columns: kSalesRegisterColumns,
        rows: List<List<Object?>>.generate(
          5001,
          (int i) => <Object?>[
            '2026-11-10',
            'INV/$i',
            'Customer',
            '',
            10000,
            900,
            900,
            0,
            11800,
          ],
        ),
      );

      tester.view.physicalSize = const Size(1366, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final AppDatabase db = AppDatabase(NativeDatabase.memory());
      addTearDown(() async {
        Session.current = null;
        await db.close();
      });

      final ProviderContainer container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(() => DateTime(2026, 11, 23, 10, 0)),
          passwordHasherProvider.overrideWithValue(
            const PasswordHasher(iterations: 10, useIsolate: false),
          ),
          reportTableProvider.overrideWith(
            (Ref ref, ReportQuery q) async => hugeTable,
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
              gstin: '32AAAAA0000A1Z5',
              stateCode: '32',
              stateName: 'Kerala',
              logoPath: null,
              invoiceFooter: '',
              appName: 'AXIAL',
              appLogoPath: null,
            ),
          );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const AxialApp(),
        ),
      );
      await tester.pumpAndSettle();
      container.read(sessionProvider.notifier).setUser(adminUser);
      await tester.pumpAndSettle();
      container.read(appRouterProvider).go('/reports/sales-register');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Export PDF'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Too many rows for a PDF. Use CSV or choose a shorter date range.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Print'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Too many rows for a PDF. Use CSV or choose a shorter date range.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'ReportScreen Print button prints report PDF via gateway when rows <= 5000',
    (WidgetTester tester) async {
      final FakePrinterGateway gateway = FakePrinterGateway();
      tester.view.physicalSize = const Size(1366, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final AppDatabase db = AppDatabase(NativeDatabase.memory());
      addTearDown(() async {
        Session.current = null;
        await db.close();
      });

      final ProviderContainer container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(() => DateTime(2026, 11, 23, 10, 0)),
          printerGatewayProvider.overrideWithValue(gateway),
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
              gstin: '32AAAAA0000A1Z5',
              stateCode: '32',
              stateName: 'Kerala',
              logoPath: null,
              invoiceFooter: '',
              appName: 'AXIAL',
              appLogoPath: null,
            ),
          );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const AxialApp(),
        ),
      );
      await tester.pumpAndSettle();
      container.read(sessionProvider.notifier).setUser(adminUser);
      await tester.pumpAndSettle();
      container.read(appRouterProvider).go('/reports/sales-register');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Print'));
      await tester.pumpAndSettle();
      expect(gateway.calls, hasLength(1));
      expect(gateway.calls.single.kind, 'dialog');
      expect(find.text('Sent to printer.'), findsOneWidget);
    },
  );
}
