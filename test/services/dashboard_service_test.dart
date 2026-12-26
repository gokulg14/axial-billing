import 'dart:math';

import 'package:axial_billing/core/errors/app_exception.dart';
import 'package:axial_billing/core/providers/clock_provider.dart';
import 'package:axial_billing/core/session/app_user.dart';
import 'package:axial_billing/core/session/role.dart';
import 'package:axial_billing/core/session/session.dart';
import 'package:axial_billing/core/utils/money.dart';
import 'package:axial_billing/data/database.dart';
import 'package:axial_billing/data/providers.dart';
import 'package:axial_billing/services/auth_service.dart';
import 'package:axial_billing/services/company_service.dart';
import 'package:axial_billing/services/dashboard_service.dart';
import 'package:axial_billing/services/item_service.dart';
import 'package:axial_billing/services/party_service.dart';
import 'package:axial_billing/services/password_hasher.dart';
import 'package:axial_billing/services/purchase_service.dart';
import 'package:axial_billing/services/sales_service.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late DateTime currentClock;
  late ItemRow itemA;
  late PartyRow keralaSupplier;
  late PartyRow keralaCustomer;
  late PartyRow tnCustomer;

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

  Future<void> seedFixture() async {
    currentClock = DateTime(2026, 11, 23, 10, 0);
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
    itemA = await container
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
    keralaSupplier = await parties.create(
      const PartyInput(
        type: 'supplier',
        name: 'Kerala Supplies',
        stateCode: '32',
        gstin: '32BBBBB1111B1Z6',
      ),
    );
    keralaCustomer = await parties.create(
      const PartyInput(type: 'customer', name: 'Ravi', stateCode: '32'),
    );
    tnCustomer = await parties.create(
      const PartyInput(
        type: 'customer',
        name: 'Meera Traders',
        stateCode: '33',
        gstin: '33AAAAA0000A1Z5',
      ),
    );

    final PurchaseService purchases = container.read(purchaseServiceProvider);
    final SalesService sales = container.read(salesServiceProvider);

    currentClock = DateTime(2026, 11, 2, 10, 0);
    await purchases.create(
      PurchaseDraft(
        date: currentClock,
        supplierId: keralaSupplier.id,
        supplierInvoiceNo: 'P-101',
        lines: <PurchaseLineInput>[
          PurchaseLineInput(itemId: itemA.id, qtyMilli: 5000, rate: 5000),
        ],
        updateItemPrices: false,
      ),
    );

    currentClock = DateTime(2026, 11, 10, 10, 0);
    await sales.create(
      SalesDraft(
        date: currentClock,
        partyId: keralaCustomer.id,
        lines: <SalesLineInput>[
          SalesLineInput(itemId: itemA.id, qtyMilli: 2000, rate: 10000),
        ],
        paymentMode: 'cash',
      ),
    );

    currentClock = DateTime(2026, 11, 15, 10, 0);
    await sales.create(
      SalesDraft(
        date: currentClock,
        partyId: tnCustomer.id,
        lines: <SalesLineInput>[
          SalesLineInput(itemId: itemA.id, qtyMilli: 1000, rate: 10000),
        ],
        paymentMode: 'upi',
      ),
    );

    currentClock = DateTime(2026, 11, 20, 10, 0);
    final SalesInvoiceRow s3 = await sales.create(
      SalesDraft(
        date: currentClock,
        partyId: keralaCustomer.id,
        lines: <SalesLineInput>[
          SalesLineInput(itemId: itemA.id, qtyMilli: 1000, rate: 10000),
        ],
        paymentMode: 'cash',
      ),
    );
    await sales.cancel(s3.id, 'Cancelled in fixture');
    currentClock = DateTime(2026, 11, 23, 10, 0);
  }

  setUp(() async {
    currentClock = DateTime(2026, 11, 23, 10, 0);
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => currentClock),
        passwordHasherProvider.overrideWithValue(
          const PasswordHasher(iterations: 10, useIsolate: false),
        ),
      ],
    );
    await container
        .read(authServiceProvider)
        .createFirstAdmin('admin1', 'Shop Admin', 'pass1234');
    Session.current = adminUser;
  });

  tearDown(() async {
    Session.current = null;
    container.dispose();
    await db.close();
  });

  test('M7 fixture loads exact Admin/Owner metrics, 7-day trend, top items, and User null profit/purchase fields', () async {
    await seedFixture();
    final DashboardService dashboard = container.read(dashboardServiceProvider);

    final DashboardData adminData = await dashboard.load();
    expect(adminData.todaySales, 0);
    expect(adminData.todayInvoices, 0);
    expect(adminData.monthSales, 35400);
    expect(adminData.monthInvoices, 2);
    expect(adminData.monthTaxableSales, 30000);
    expect(adminData.todayPurchases, 0);
    expect(adminData.monthPurchases, 29500);
    expect(adminData.todayProfit, 0);
    expect(adminData.monthProfit, 15000);
    expect(adminData.monthMarginX10, 500);
    expect(adminData.lowStockCount, 1); // T-A stock 12000 <= reorder 15000
    expect(adminData.lowStockItems!.single.name, 'T-A');
    expect(adminData.last7Days, hasLength(7));
    expect(adminData.last7Days.first.date, '2026-11-17');
    expect(adminData.last7Days.last.date, '2026-11-23');
    // Cancelled S3 on 2026-11-20 does not contribute to last7Days.
    expect(adminData.last7Days.every((DayTotal d) => d.total == 0), isTrue);
    expect(adminData.topItems!.single.name, 'T-A');
    expect(adminData.topItems!.single.qtyMilli, 3000);
    expect(adminData.topItems!.single.amount, 35400);

    // User sees sales cards and 7-day chart only; profit/purchases/lowStock/topItems are null.
    Session.current = staffUser;
    final DashboardData userData = await dashboard.load();
    expect(userData.monthSales, 35400);
    expect(userData.monthInvoices, 2);
    expect(userData.last7Days, hasLength(7));
    expect(userData.todayPurchases, isNull);
    expect(userData.monthPurchases, isNull);
    expect(userData.todayProfit, isNull);
    expect(userData.monthProfit, isNull);
    expect(userData.monthMarginX10, isNull);
    expect(userData.lowStockCount, isNull);
    expect(userData.lowStockItems, isNull);
    expect(userData.topItems, isNull);

    // Null session throws errNotAllowed.
    Session.current = null;
    await expectLater(
      dashboard.load(),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errNotAllowed',
        ),
      ),
    );
  });

  test('loss sale gives negative profit and negative margin, topItems breaks ties by name, lowStock caps at 5, and 7-day chart orders oldest first', () async {
    await seedFixture();
    final ItemService items = container.read(itemServiceProvider);
    final SalesService sales = container.read(salesServiceProvider);
    final DashboardService dashboard = container.read(dashboardServiceProvider);

    // Create 6 additional low-stock items (total 7) -> lowStockItems caps at 5 while count = 7.
    final List<ItemRow> lowOnes = <ItemRow>[];
    for (int i = 1; i <= 6; i++) {
      lowOnes.add(
        await items.create(
          ItemInput(
            name: 'Low_$i',
            hsn: '9999',
            unit: 'Nos',
            purchasePrice: 10000,
            sellingPrice: 1000,
            mrp: 10000,
            taxRateId: 1, // 0%
            openingStockMilli: 5000,
            reorderLevelMilli: 10000,
          ),
        ),
      );
    }

    // Create 2 tie-amount items selling 500 each on 2026-11-23 + loss sale of Low_1 (cost 10000 -> price 1000).
    currentClock = DateTime(2026, 11, 23, 14, 0);
    await sales.create(
      SalesDraft(
        date: currentClock,
        partyId: keralaCustomer.id,
        lines: <SalesLineInput>[
          SalesLineInput(itemId: lowOnes[1].id, qtyMilli: 1000, rate: 5000),
          SalesLineInput(itemId: lowOnes[0].id, qtyMilli: 1000, rate: 5000),
          SalesLineInput(itemId: lowOnes[2].id, qtyMilli: 4000, rate: 1000),
        ],
        paymentMode: 'cash',
      ),
    );

    final DashboardData data = await dashboard.load();
    expect(data.lowStockCount, 7);
    expect(data.lowStockItems, hasLength(5));
    expect(data.todaySales, 14000);
    expect(data.todayInvoices, 1);
    expect(data.last7Days.last.total, 14000);
    // Today profit = taxable (5000+5000+4000 = 14000) - cost (10000+10000+40000 = 60000) = -46000.
    expect(data.todayProfit, -46000);
    // Month profit = 15000 + (-46000) = -31000; monthTaxable = 30000 + 14000 = 44000; margin = -roundHalfUp(31000*1000/44000) = -705.
    expect(data.monthProfit, -31000);
    expect(data.monthMarginX10, -705);
    // Tie break: Low_1 comes before Low_2 when both have amount 5000.
    final List<TopItem> tied = data.topItems!
        .where((TopItem t) => t.amount == 5000)
        .toList();
    expect(tied.map((TopItem t) => t.name).toList(), <String>[
      'Low_1',
      'Low_2',
    ]);
  });

  test('SQLite overflow-safe line cost formula matches BigInt/divRoundHalfUp for 10 random pairs and max limits', () async {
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
    final int taxRateId = 1;
    final int itemId =
        (await container
                .read(itemServiceProvider)
                .create(
                  ItemInput(
                    name: 'Math Item',
                    hsn: '',
                    unit: 'Nos',
                    purchasePrice: 100,
                    sellingPrice: 100,
                    mrp: 100,
                    taxRateId: taxRateId,
                  ),
                ))
            .id;
    final int customerId =
        (await container.read(partyServiceProvider).walkIn()).id;
    final int invId = await db
        .into(db.salesInvoices)
        .insert(
          SalesInvoicesCompanion.insert(
            invoiceNo: 'MATH-1',
            partyId: customerId,
            invoiceDate: '2026-11-23',
            status: 'active',
            subtotal: 0,
            discountTotal: 0,
            taxableTotal: 0,
            cgstTotal: 0,
            sgstTotal: 0,
            igstTotal: 0,
            roundOff: 0,
            grandTotal: 0,
            paymentMode: 'cash',
            notes: '',
            createdBy: 1,
            createdAt: '2026-11-23T10:00:00',
          ),
        );

    final Random rng = Random(42);
    final List<({int qty, int cost})> pairs = <({int qty, int cost})>[
      (qty: 9999999999, cost: 1000000000),
      for (int i = 0; i < 10; i++)
        (qty: rng.nextInt(5000000) + 1, cost: rng.nextInt(10000000) + 1),
    ];

    for (final ({int qty, int cost}) pair in pairs) {
      final QueryRow row = await db
          .customSelect(
            'SELECT ((? / 1000) * ?) + (((? % 1000) * ? + 500) / 1000) AS line_cost',
            variables: <Variable<Object>>[
              Variable<int>(pair.qty),
              Variable<int>(pair.cost),
              Variable<int>(pair.qty),
              Variable<int>(pair.cost),
            ],
          )
          .getSingle();
      final int sqlCost = row.read<int>('line_cost');
      final int expectedBigInt =
          ((BigInt.from(pair.qty) * BigInt.from(pair.cost) +
                      BigInt.from(500)) ~/
                  BigInt.from(1000))
              .toInt();
      expect(
        sqlCost,
        expectedBigInt,
        reason: 'Failed for qty=${pair.qty}, cost=${pair.cost}',
      );
      if (pair.qty < 9999999999) {
        expect(sqlCost, divRoundHalfUp(pair.qty * pair.cost, 1000));
      }
    }

    // Also store max pair inside a sales line and verify DashboardService computes profit cleanly.
    await db
        .into(db.salesInvoiceItems)
        .insert(
          SalesInvoiceItemsCompanion.insert(
            invoiceId: invId,
            itemId: itemId,
            itemName: 'Math Item',
            hsn: '',
            unit: 'Nos',
            qtyMilli: 9999999999,
            rate: 100,
            discount: 0,
            costPrice: 1000000000,
            taxPercentX100: 0,
            taxable: 1000000000,
            cgst: 0,
            sgst: 0,
            igst: 0,
            lineTotal: 1000000000,
          ),
        );
    final DashboardData d = await container
        .read(dashboardServiceProvider)
        .load();
    final int expectedMaxCost =
        ((BigInt.from(9999999999) * BigInt.from(1000000000) +
                    BigInt.from(500)) ~/
                BigInt.from(1000))
            .toInt();
    expect(d.monthProfit, 1000000000 - expectedMaxCost);
  });
}
