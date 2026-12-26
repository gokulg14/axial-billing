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
import 'package:axial_billing/services/auth_service.dart';
import 'package:axial_billing/services/company_service.dart';
import 'package:axial_billing/services/item_service.dart';
import 'package:axial_billing/services/party_service.dart';
import 'package:axial_billing/services/password_hasher.dart';
import 'package:axial_billing/services/purchase_service.dart';
import 'package:axial_billing/services/sales_service.dart';
import 'package:drift/native.dart';
import 'package:fl_chart/fl_chart.dart';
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
    fullName: 'Cashier',
    role: Role.user,
    mustChangePassword: false,
  );

  Future<ProviderContainer> pumpDashboard(
    WidgetTester tester, {
    required AppUser actor,
    Locale locale = const Locale('en'),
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
            reorderLevelMilli: 15000,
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
    container.read(appRouterProvider).go('/dashboard');
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets(
    'Admin sees all 6 KPI cards, 7-day BarChart (7 bars), top items, low stock, and quick actions',
    (WidgetTester tester) async {
      await pumpDashboard(tester, actor: adminUser);
      expect(tester.takeException(), isNull);

      expect(find.text('Today sales'), findsOneWidget);
      expect(find.text('Month sales'), findsOneWidget);
      expect(find.text('Month purchases'), findsOneWidget);
      expect(find.text('Gross profit (month)'), findsOneWidget);
      expect(find.text('Margin %'), findsOneWidget);
      expect(find.text('Low stock items'), findsOneWidget);

      expect(
        find.text('₹354.00'),
        findsWidgets,
      ); // Month sales & Top item total
      expect(find.text('₹295.00'), findsOneWidget);
      expect(find.text('₹150.00'), findsOneWidget);
      expect(find.text('50.0%'), findsOneWidget);
      expect(find.text('2 invoices'), findsOneWidget);
      expect(find.text('T-A'), findsNWidgets(2)); // top items + low stock

      expect(find.text('New Sale'), findsOneWidget);
      expect(find.text('New Purchase'), findsOneWidget);
      expect(find.text('Open Items'), findsOneWidget);

      final BarChart chart = tester.widget<BarChart>(find.byType(BarChart));
      expect(chart.data.barGroups, hasLength(7));
    },
  );

  testWidgets(
    'User role sees sales cards and 7-day chart only; profit, purchases, top items, and low stock hidden',
    (WidgetTester tester) async {
      await pumpDashboard(tester, actor: staffUser);
      expect(tester.takeException(), isNull);

      expect(find.text('Today sales'), findsOneWidget);
      expect(find.text('Month sales'), findsOneWidget);
      expect(find.text('₹354.00'), findsOneWidget);
      expect(find.text('New Sale'), findsOneWidget);

      expect(find.text('Month purchases'), findsNothing);
      expect(find.text('Gross profit (month)'), findsNothing);
      expect(find.text('Margin %'), findsNothing);
      expect(find.text('Low stock items'), findsNothing);
      expect(find.text('Top 5 items (this month)'), findsNothing);
      expect(find.text('New Purchase'), findsNothing);

      final BarChart chart = tester.widget<BarChart>(find.byType(BarChart));
      expect(chart.data.barGroups, hasLength(7));
    },
  );

  testWidgets('Dashboard renders with zero overflow at 1366x768 in Malayalam', (
    WidgetTester tester,
  ) async {
    await pumpDashboard(tester, actor: adminUser, locale: const Locale('ml'));
    expect(tester.takeException(), isNull);
    expect(find.byType(BarChart), findsOneWidget);
  });
}
