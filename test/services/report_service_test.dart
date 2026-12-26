import 'package:axial_billing/core/errors/app_exception.dart';
import 'package:axial_billing/core/providers/clock_provider.dart';
import 'package:axial_billing/core/session/app_user.dart';
import 'package:axial_billing/core/session/role.dart';
import 'package:axial_billing/core/session/session.dart';
import 'package:axial_billing/data/database.dart';
import 'package:axial_billing/data/providers.dart';
import 'package:axial_billing/services/auth_service.dart';
import 'package:axial_billing/services/company_service.dart';
import 'package:axial_billing/services/item_service.dart';
import 'package:axial_billing/services/party_service.dart';
import 'package:axial_billing/services/password_hasher.dart';
import 'package:axial_billing/services/purchase_service.dart';
import 'package:axial_billing/services/report_service.dart';
import 'package:axial_billing/services/sales_service.dart';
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
  const AppUser ownerUser = AppUser(
    id: 2,
    username: 'owner',
    fullName: 'Owner',
    role: Role.owner,
    mustChangePassword: false,
  );
  const AppUser staffUser = AppUser(
    id: 3,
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

    // P1 on 2026-11-02: 5 units at Rs 50.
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

    // S1 on 2026-11-10: 2 units, Kerala customer.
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

    // S2 on 2026-11-15: 1 unit, TN customer.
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

    // S3 on 2026-11-20: 1 unit, then cancelled.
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

  test('M7 fixture matches sales register, purchase register, GST summary, HSN summary, and empty range', () async {
    await seedFixture();
    final ReportService reports = container.read(reportServiceProvider);

    final ReportTable salesReg = await reports.salesRegister(
      '2026-11-01',
      '2026-11-30',
    );
    expect(salesReg.rows, hasLength(2));
    expect(salesReg.rows[0][1], 'INV/2026-27/0001');
    expect(salesReg.rows[0][2], 'Ravi');
    expect(salesReg.rows[1][1], 'INV/2026-27/0002');
    expect(salesReg.rows[1][2], 'Meera Traders');
    expect(salesReg.totals, <Object?>[
      'Total',
      '',
      '',
      '',
      30000,
      1800,
      1800,
      1800,
      35400,
    ]);

    final ReportTable purReg = await reports.purchaseRegister(
      '2026-11-01',
      '2026-11-30',
    );
    expect(purReg.rows, hasLength(1));
    expect(purReg.rows.single[1], 'PUR/2026-27/0001');
    expect(purReg.rows.single[3], 'P-101');
    expect(purReg.totals, <Object?>[
      'Total',
      '',
      '',
      '',
      '',
      25000,
      2250,
      2250,
      0,
      29500,
    ]);

    final ReportTable gst = await reports.gstSummary(
      '2026-11-01',
      '2026-11-30',
    );
    expect(gst.totals, isNull);
    expect(gst.rows, <List<Object?>>[
      <Object?>['CGST', 1800, 2250, -450],
      <Object?>['SGST', 1800, 2250, -450],
      <Object?>['IGST', 1800, 0, 1800],
      <Object?>['Total', 5400, 4500, 900],
    ]);

    final ReportTable hsn = await reports.hsnSummary(
      '2026-11-01',
      '2026-11-30',
    );
    expect(hsn.rows, hasLength(1));
    expect(hsn.rows.single, <Object?>[
      '1234',
      'T-A',
      'Nos',
      3000,
      1800,
      30000,
      1800,
      1800,
      1800,
      5400,
    ]);
    expect(hsn.totals, <Object?>[
      'Total',
      '',
      '',
      3000,
      null,
      30000,
      1800,
      1800,
      1800,
      5400,
    ]);

    final ReportTable empty = await reports.salesRegister(
      '2025-01-01',
      '2025-01-31',
    );
    expect(empty.rows, isEmpty);
    expect(empty.totals, <Object?>['Total', '', '', '', 0, 0, 0, 0, 0]);
  });

  test('HSN grouping separates units and rates, keeps commas intact, cuts >60 chars with ellipsis, and excludes out-of-range dates', () async {
    await seedFixture();
    final ItemService items = container.read(itemServiceProvider);
    final SalesService sales = container.read(salesServiceProvider);
    final ReportService reports = container.read(reportServiceProvider);

    // T-B (HSN 5678, Nos, 5%), T-D (HSN 5678, Kg, 5%), and 18% HSN 5678 item + comma name.
    final ItemRow itemB = await items.create(
      const ItemInput(
        name: 'T-B, Special',
        hsn: '5678',
        unit: 'Nos',
        purchasePrice: 20000,
        sellingPrice: 25050,
        mrp: 26000,
        taxRateId: 2, // 5%
        openingStockMilli: 20000,
      ),
    );
    final ItemRow itemD = await items.create(
      const ItemInput(
        name: 'T-D',
        hsn: '5678',
        unit: 'Kg',
        purchasePrice: 4000,
        sellingPrice: 9999,
        mrp: 10000,
        taxRateId: 2, // 5%
        openingStockMilli: 12500,
      ),
    );
    final ItemRow itemE18 = await items.create(
      const ItemInput(
        name: 'Item 5678-18',
        hsn: '5678',
        unit: 'Nos',
        purchasePrice: 5000,
        sellingPrice: 10000,
        mrp: 11000,
        taxRateId: 3, // 18%
        openingStockMilli: 10000,
      ),
    );

    // Boundary dates: 2026-10-31 excluded, 2026-11-01 & 2026-11-30 included.
    currentClock = DateTime(2026, 11, 30, 12, 0);
    await sales.create(
      SalesDraft(
        date: DateTime(2026, 10, 31),
        partyId: keralaCustomer.id,
        lines: <SalesLineInput>[
          SalesLineInput(itemId: itemA.id, qtyMilli: 1000, rate: 10000),
        ],
        paymentMode: 'cash',
      ),
    );
    await sales.create(
      SalesDraft(
        date: DateTime(2026, 11, 1),
        partyId: keralaCustomer.id,
        lines: <SalesLineInput>[
          SalesLineInput(itemId: itemB.id, qtyMilli: 1000, rate: 25050),
          SalesLineInput(itemId: itemD.id, qtyMilli: 1000, rate: 9999),
          SalesLineInput(itemId: itemE18.id, qtyMilli: 1000, rate: 10000),
        ],
        paymentMode: 'cash',
      ),
    );
    await sales.create(
      SalesDraft(
        date: DateTime(2026, 11, 30),
        partyId: keralaCustomer.id,
        lines: <SalesLineInput>[
          SalesLineInput(itemId: itemB.id, qtyMilli: 1000, rate: 25050),
        ],
        paymentMode: 'cash',
      ),
    );

    // Add 12 long-named items under HSN 8888, Nos, 18% -> cut at 60 + '...'.
    final List<SalesLineInput> longLines = <SalesLineInput>[];
    for (int i = 1; i <= 12; i++) {
      final ItemRow li = await items.create(
        ItemInput(
          name: 'LongProduct_${i.toString().padLeft(2, '0')}',
          hsn: '8888',
          unit: 'Nos',
          purchasePrice: 100,
          sellingPrice: 200,
          mrp: 300,
          taxRateId: 3,
          openingStockMilli: 10000,
        ),
      );
      longLines.add(SalesLineInput(itemId: li.id, qtyMilli: 1000, rate: 200));
    }
    await sales.create(
      SalesDraft(
        date: currentClock,
        partyId: keralaCustomer.id,
        lines: longLines,
        paymentMode: 'cash',
      ),
    );

    final ReportTable salesNov = await reports.salesRegister(
      '2026-11-01',
      '2026-11-30',
    );
    expect(salesNov.rows.first[0], '2026-11-01');
    expect(salesNov.rows.last[0], '2026-11-30');
    expect(
      salesNov.rows.where((List<Object?> r) => r[0] == '2026-10-31'),
      isEmpty,
    );

    final ReportTable hsn = await reports.hsnSummary(
      '2026-11-01',
      '2026-11-30',
    );
    expect(hsn.rows, hasLength(5));
    // Ordered by hsn, unit, tax rate: 1234, 5678(Kg,5%), 5678(Nos,5%), 5678(Nos,18%), 8888
    expect(hsn.rows[1][0], '5678');
    expect(hsn.rows[1][2], 'Kg');
    expect(hsn.rows[2][0], '5678');
    expect(hsn.rows[2][1], 'T-B, Special');
    expect(hsn.rows[2][2], 'Nos');
    expect(hsn.rows[2][4], 500);
    expect(hsn.rows[3][0], '5678');
    expect(hsn.rows[3][2], 'Nos');
    expect(hsn.rows[3][4], 1800);
    final String cutItems = hsn.rows[4][1] as String;
    expect(cutItems.endsWith('...'), isTrue);
    expect(cutItems.length, 63); // 60 chars + '...'
  });

  test(
    'enforces permissions for every role and validates date range bounds',
    () async {
      final ReportService reports = container.read(reportServiceProvider);

      for (final String bad in <String>['bad', '2026-02-29']) {
        await expectLater(
          reports.salesRegister(bad, '2026-11-30'),
          throwsA(
            isA<AppException>().having(
              (AppException e) => e.key,
              'key',
              'errInvalidDateRange',
            ),
          ),
        );
      }
      await expectLater(
        reports.salesRegister('2026-12-01', '2026-11-30'),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.key,
            'key',
            'errInvalidDateRange',
          ),
        ),
      );

      // Owner and Admin can open all 4 reports.
      for (final AppUser actor in <AppUser>[ownerUser, adminUser]) {
        Session.current = actor;
        await reports.salesRegister('2026-11-01', '2026-11-30');
        await reports.purchaseRegister('2026-11-01', '2026-11-30');
        await reports.gstSummary('2026-11-01', '2026-11-30');
        await reports.hsnSummary('2026-11-01', '2026-11-30');
      }

      // User can open salesRegister only.
      Session.current = staffUser;
      await reports.salesRegister('2026-11-01', '2026-11-30');
      for (final Future<Object?> Function() denied
          in <Future<Object?> Function()>[
            () => reports.purchaseRegister('2026-11-01', '2026-11-30'),
            () => reports.gstSummary('2026-11-01', '2026-11-30'),
            () => reports.hsnSummary('2026-11-01', '2026-11-30'),
          ]) {
        await expectLater(
          denied(),
          throwsA(
            isA<AppException>().having(
              (AppException e) => e.key,
              'key',
              'errNotAllowed',
            ),
          ),
        );
      }

      // Null session denied everywhere.
      Session.current = null;
      for (final Future<Object?> Function() denied
          in <Future<Object?> Function()>[
            () => reports.salesRegister('2026-11-01', '2026-11-30'),
            () => reports.purchaseRegister('2026-11-01', '2026-11-30'),
            () => reports.gstSummary('2026-11-01', '2026-11-30'),
            () => reports.hsnSummary('2026-11-01', '2026-11-30'),
          ]) {
        await expectLater(
          denied(),
          throwsA(
            isA<AppException>().having(
              (AppException e) => e.key,
              'key',
              'errNotAllowed',
            ),
          ),
        );
      }
    },
  );
}
