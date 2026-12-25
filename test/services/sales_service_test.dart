import 'dart:convert';

import 'package:axial_billing/core/errors/app_exception.dart';
import 'package:axial_billing/core/session/app_user.dart';
import 'package:axial_billing/core/session/role.dart';
import 'package:axial_billing/core/session/session.dart';
import 'package:axial_billing/data/database.dart';
import 'package:axial_billing/data/repositories/company_repository.dart';
import 'package:axial_billing/data/repositories/item_repository.dart';
import 'package:axial_billing/data/repositories/number_series_repository.dart';
import 'package:axial_billing/data/repositories/party_repository.dart';
import 'package:axial_billing/data/repositories/sales_repository.dart';
import 'package:axial_billing/data/repositories/settings_repository.dart';
import 'package:axial_billing/data/repositories/stock_repository.dart';
import 'package:axial_billing/data/repositories/tax_rate_repository.dart';
import 'package:axial_billing/services/audit_service.dart';
import 'package:axial_billing/services/company_service.dart';
import 'package:axial_billing/services/item_service.dart';
import 'package:axial_billing/services/number_series_service.dart';
import 'package:axial_billing/services/party_service.dart';
import 'package:axial_billing/services/sales_service.dart';
import 'package:axial_billing/services/settings_service.dart';
import 'package:axial_billing/services/stock_service.dart';
import 'package:axial_billing/services/tax_service.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late CompanyService companyService;
  late SettingsService settingsService;
  late StockService stockService;
  late ItemService itemService;
  late PartyService partyService;
  late NumberSeriesService numberSeriesService;
  late AuditService auditService;
  late SalesRepository salesRepo;
  late ItemRepository itemRepo;
  late StockRepository stockRepo;
  late DateTime currentClock;

  const AppUser adminUser = AppUser(
    id: 1,
    username: 'admin',
    fullName: 'Admin',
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
    username: 'staff',
    fullName: 'Staff',
    role: Role.user,
    mustChangePassword: false,
  );

  late ItemRow itemA;
  late ItemRow itemB;
  late ItemRow itemC;
  late ItemRow itemD;
  late PartyRow walkIn;
  late PartyRow ravi;
  late PartyRow meera;
  late PartyRow keralaSupplies;

  SalesService makeSalesService() => SalesService(
    db,
    stockService,
    numberSeriesService,
    auditService,
    const TaxService(),
    settingsService,
    companyService,
    clock: () => currentClock,
  );

  Future<void> seedUsers() async {
    await db
        .into(db.users)
        .insert(
          UsersCompanion.insert(
            id: const Value<int>(1),
            username: 'admin',
            passwordHash: 'pbkdf2\$1\$AA==\$AA==',
            fullName: 'Admin',
            role: 'admin',
            createdAt: '2026-12-17T10:00:00',
          ),
        );
    await db
        .into(db.users)
        .insert(
          UsersCompanion.insert(
            id: const Value<int>(2),
            username: 'owner',
            passwordHash: 'pbkdf2\$1\$AA==\$AA==',
            fullName: 'Owner',
            role: 'owner',
            createdAt: '2026-12-17T10:00:00',
          ),
        );
    await db
        .into(db.users)
        .insert(
          UsersCompanion.insert(
            id: const Value<int>(3),
            username: 'staff',
            passwordHash: 'pbkdf2\$1\$AA==\$AA==',
            fullName: 'Staff',
            role: 'user',
            createdAt: '2026-12-17T10:00:00',
          ),
        );
  }

  Future<void> seedCompany() async {
    await companyService.save(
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
  }

  Future<void> seedFixtures() async {
    await seedUsers();
    await seedCompany();
    itemA = await itemService.create(
      const ItemInput(
        name: 'T-A',
        code: 'TA',
        hsn: '1234',
        unit: 'Nos',
        purchasePrice: 5000,
        sellingPrice: 10000,
        mrp: 10000,
        taxRateId: 3,
        openingStockMilli: 10000,
      ),
    );
    itemB = await itemService.create(
      const ItemInput(
        name: 'T-B',
        code: 'TB',
        hsn: '5678',
        unit: 'Nos',
        purchasePrice: 20000,
        sellingPrice: 25050,
        mrp: 25050,
        taxRateId: 2,
        openingStockMilli: 20000,
      ),
    );
    itemC = await itemService.create(
      const ItemInput(
        name: 'T-C',
        code: 'TC',
        hsn: '9999',
        unit: 'Nos',
        purchasePrice: 500,
        sellingPrice: 1000,
        mrp: 1000,
        taxRateId: 1,
        openingStockMilli: 100000,
      ),
    );
    itemD = await itemService.create(
      const ItemInput(
        name: 'T-D',
        code: 'TD',
        hsn: '5678',
        unit: 'Kg',
        purchasePrice: 4000,
        sellingPrice: 9999,
        mrp: 9999,
        taxRateId: 2,
        openingStockMilli: 12500,
      ),
    );
    walkIn = await partyService.walkIn();
    ravi = await partyService.create(
      const PartyInput(type: 'customer', name: 'Ravi', stateCode: '32'),
    );
    meera = await partyService.create(
      const PartyInput(
        type: 'customer',
        name: 'Meera Traders',
        stateCode: '33',
        gstin: '33AAAAA0000A1Z5',
      ),
    );
    keralaSupplies = await partyService.create(
      const PartyInput(
        type: 'supplier',
        name: 'Kerala Supplies',
        stateCode: '32',
        gstin: '32BBBBB1111B1Z6',
      ),
    );
  }

  setUp(() {
    currentClock = DateTime(2026, 12, 17, 11, 0);
    db = AppDatabase(NativeDatabase.memory());
    final SettingsRepository settingsRepo = SettingsRepository(db);
    final CompanyRepository companyRepo = CompanyRepository(db);
    final TaxRateRepository taxRepo = TaxRateRepository(db);
    final PartyRepository partyRepo = PartyRepository(db);
    final NumberSeriesRepository seriesRepo = NumberSeriesRepository(db);
    itemRepo = ItemRepository(db);
    stockRepo = StockRepository(db);
    salesRepo = SalesRepository(db);
    auditService = AuditService(db, currentUserId: () => Session.current?.id);
    settingsService = SettingsService(db, settingsRepo, auditService);
    companyService = CompanyService(db, companyRepo, auditService);
    stockService = StockService(
      db,
      itemRepo,
      stockRepo,
      auditService,
      clock: () => currentClock,
    );
    itemService = ItemService(
      db,
      itemRepo,
      taxRepo,
      stockService,
      auditService,
      clock: () => currentClock,
    );
    partyService = PartyService(db, partyRepo, companyRepo, auditService);
    numberSeriesService = NumberSeriesService(db, seriesRepo, settingsRepo);
    Session.current = adminUser;
  });

  tearDown(() async {
    Session.current = null;
    await db.close();
  });

  test('preview equals create, reduces stock, writes movement and sequential numbers', () async {
    await seedFixtures();
    final SalesService salesService = makeSalesService();

    final SalesDraft draft1 = SalesDraft(
      date: currentClock,
      partyId: ravi.id,
      lines: <SalesLineInput>[
        SalesLineInput(itemId: itemA.id, qtyMilli: 2000, rate: 10000),
      ],
      paymentMode: 'upi',
      notes: 'Counter sale',
    );

    final SalesPreview preview = await salesService.preview(draft1);
    expect(preview.totals.taxableTotal, 20000);
    expect(preview.totals.cgst, 1800);
    expect(preview.totals.sgst, 1800);
    expect(preview.totals.igst, 0);
    expect(preview.totals.grandTotal, 23600);
    // Preview performs no writes and allocates no numbers.
    expect(await salesRepo.latestActiveDate(), isNull);
    expect((await itemRepo.findById(itemA.id))!.stockQtyMilli, 10000);

    final SalesInvoiceRow inv1 = await salesService.create(draft1);
    expect(inv1.invoiceNo, 'INV/2026-27/0001');
    expect(inv1.subtotal, preview.totals.subtotal);
    expect(inv1.discountTotal, preview.totals.discountTotal);
    expect(inv1.taxableTotal, preview.totals.taxableTotal);
    expect(inv1.cgstTotal, preview.totals.cgst);
    expect(inv1.sgstTotal, preview.totals.sgst);
    expect(inv1.igstTotal, preview.totals.igst);
    expect(inv1.roundOff, preview.totals.roundOff);
    expect(inv1.grandTotal, preview.totals.grandTotal);
    expect((await itemRepo.findById(itemA.id))!.stockQtyMilli, 8000);

    final List<SalesInvoiceItemRow> lines1 = await salesRepo.findLines(inv1.id);
    expect(lines1, hasLength(1));
    expect(lines1.first.costPrice, 5000);
    expect(lines1.first.taxPercentX100, 1800);

    final List<StockMovementRow> moves = await stockRepo.listChronological(
      itemA.id,
    );
    expect(moves.last.refType, 'sale');
    expect(moves.last.refId, inv1.id);
    expect(moves.last.qtyOutMilli, 2000);
    expect(moves.last.note, 'INV/2026-27/0001');

    final SalesInvoiceRow inv2 = await salesService.create(
      SalesDraft(
        date: currentClock,
        partyId: walkIn.id,
        lines: <SalesLineInput>[
          SalesLineInput(itemId: itemC.id, qtyMilli: 1000, rate: 1000),
        ],
      ),
    );
    expect(inv2.invoiceNo, 'INV/2026-27/0002');
  });

  test('other-state customer receives IGST only', () async {
    await seedFixtures();
    final SalesService salesService = makeSalesService();

    final SalesInvoiceRow inv = await salesService.create(
      SalesDraft(
        date: currentClock,
        partyId: meera.id,
        lines: <SalesLineInput>[
          SalesLineInput(itemId: itemA.id, qtyMilli: 2000, rate: 10000),
        ],
      ),
    );
    expect(inv.cgstTotal, 0);
    expect(inv.sgstTotal, 0);
    expect(inv.igstTotal, 3600);
    expect(inv.grandTotal, 23600);
  });

  test('stock shortage on second line or duplicate item lines rolls back stock and number', () async {
    await seedFixtures();
    final SalesService salesService = makeSalesService();

    // First line uses valid T-B (20000 available), second line asks 11000 of T-A (10000 available).
    await expectLater(
      salesService.create(
        SalesDraft(
          date: currentClock,
          partyId: ravi.id,
          lines: <SalesLineInput>[
            SalesLineInput(itemId: itemB.id, qtyMilli: 2000, rate: 25050),
            SalesLineInput(itemId: itemA.id, qtyMilli: 11000, rate: 10000),
          ],
        ),
      ),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errNotEnoughStock',
        ),
      ),
    );
    expect((await itemRepo.findById(itemB.id))!.stockQtyMilli, 20000);
    expect((await itemRepo.findById(itemA.id))!.stockQtyMilli, 10000);

    // Duplicate item lines (6 + 6 > 10) also fail and keep INV/2026-27/0001 unused.
    await expectLater(
      salesService.create(
        SalesDraft(
          date: currentClock,
          partyId: ravi.id,
          lines: <SalesLineInput>[
            SalesLineInput(itemId: itemA.id, qtyMilli: 6000, rate: 10000),
            SalesLineInput(itemId: itemA.id, qtyMilli: 6000, rate: 10000),
          ],
        ),
      ),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errNotEnoughStock',
        ),
      ),
    );

    final SalesInvoiceRow valid = await salesService.create(
      SalesDraft(
        date: currentClock,
        partyId: ravi.id,
        lines: <SalesLineInput>[
          SalesLineInput(itemId: itemA.id, qtyMilli: 1000, rate: 10000),
        ],
      ),
    );
    expect(valid.invoiceNo, 'INV/2026-27/0001');
  });

  test('rejects missing company, inactive items/parties, supplier party, bad lines, payment, notes', () async {
    final SalesService salesService = makeSalesService();

    // No company row yet.
    await expectLater(
      salesService.create(
        SalesDraft(
          date: currentClock,
          partyId: 1,
          lines: const <SalesLineInput>[
            SalesLineInput(itemId: 1, qtyMilli: 1000, rate: 1000),
          ],
        ),
      ),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errCompanySetup',
        ),
      ),
    );

    await seedFixtures();

    await expectLater(
      salesService.create(
        SalesDraft(
          date: currentClock,
          partyId: ravi.id,
          lines: const <SalesLineInput>[],
        ),
      ),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errNoLines',
        ),
      ),
    );

    final List<SalesLineInput> tooMany = List<SalesLineInput>.generate(
      201,
      (_) => SalesLineInput(itemId: itemC.id, qtyMilli: 1, rate: 1000),
    );
    await expectLater(
      salesService.create(
        SalesDraft(date: currentClock, partyId: ravi.id, lines: tooMany),
      ),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errTooManyLines',
        ),
      ),
    );

    await expectLater(
      salesService.create(
        SalesDraft(
          date: currentClock,
          partyId: keralaSupplies.id,
          lines: <SalesLineInput>[
            SalesLineInput(itemId: itemA.id, qtyMilli: 1000, rate: 10000),
          ],
        ),
      ),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errPartyNotCustomer',
        ),
      ),
    );

    await itemService.setActive(itemD.id, false);
    await expectLater(
      salesService.create(
        SalesDraft(
          date: currentClock,
          partyId: ravi.id,
          lines: <SalesLineInput>[
            SalesLineInput(itemId: itemD.id, qtyMilli: 1000, rate: 9999),
          ],
        ),
      ),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errItemNotFound',
        ),
      ),
    );

    await partyService.setActive(meera.id, false);
    await expectLater(
      salesService.create(
        SalesDraft(
          date: currentClock,
          partyId: meera.id,
          lines: <SalesLineInput>[
            SalesLineInput(itemId: itemA.id, qtyMilli: 1000, rate: 10000),
          ],
        ),
      ),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errPartyNotFound',
        ),
      ),
    );

    await expectLater(
      salesService.create(
        SalesDraft(
          date: currentClock,
          partyId: ravi.id,
          lines: <SalesLineInput>[
            SalesLineInput(itemId: itemA.id, qtyMilli: 1000, rate: 10000),
          ],
          paymentMode: 'bitcoin',
        ),
      ),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errInvalidPaymentMode',
        ),
      ),
    );

    await expectLater(
      salesService.create(
        SalesDraft(
          date: currentClock,
          partyId: ravi.id,
          lines: <SalesLineInput>[
            SalesLineInput(itemId: itemA.id, qtyMilli: 1000, rate: 10000),
          ],
          notes: 'N' * 501,
        ),
      ),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errNotesTooLong',
        ),
      ),
    );
  });

  test('settings prices_include_tax, round_off off, discount_mode amount, allow_negative_stock on', () async {
    await seedFixtures();
    final SalesService salesService = makeSalesService();

    await settingsService.set('prices_include_tax', '1');
    await settingsService.set('round_off', '0');
    await settingsService.set('discount_mode', 'amount');
    await settingsService.set('allow_negative_stock', '1');

    // Selling 15 units of T-A (opening stock 10) succeeds with negative stock enabled,
    // rate 11800 inclusive with 0 discount -> taxable 150000, tax 27000, total 177000;
    // plus T-B qty 1 at 25050 inclusive, 50 paise discount -> net 25000.
    final SalesInvoiceRow inv = await salesService.create(
      SalesDraft(
        date: currentClock,
        partyId: ravi.id,
        lines: <SalesLineInput>[
          SalesLineInput(itemId: itemA.id, qtyMilli: 15000, rate: 11800),
          SalesLineInput(
            itemId: itemD.id,
            qtyMilli: 1000,
            rate: 9999,
            discountValue: 100,
          ),
        ],
      ),
    );
    expect((await itemRepo.findById(itemA.id))!.stockQtyMilli, -5000);
    expect(inv.taxableTotal, 159428);
    expect(inv.cgstTotal, 13735);
    expect(inv.sgstTotal, 13736);
    expect(inv.grandTotal, 186899);
    expect(inv.roundOff, 0);
    expect(inv.discountTotal, 100);
  });

  test(
    'date rules per role and clock guard with and without confirmation',
    () async {
      await seedFixtures();
      final SalesService salesService = makeSalesService();

      // Future date rejected for all roles.
      await expectLater(
        salesService.create(
          SalesDraft(
            date: currentClock.add(const Duration(days: 1)),
            partyId: ravi.id,
            lines: <SalesLineInput>[
              SalesLineInput(itemId: itemA.id, qtyMilli: 1000, rate: 10000),
            ],
          ),
        ),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.key,
            'key',
            'errFutureDate',
          ),
        ),
      );

      // Admin allows first day of previous FY (2025-04-01) and rejects 2025-03-31.
      await expectLater(
        salesService.create(
          SalesDraft(
            date: DateTime(2025, 3, 31),
            partyId: ravi.id,
            lines: <SalesLineInput>[
              SalesLineInput(itemId: itemA.id, qtyMilli: 1000, rate: 10000),
            ],
          ),
        ),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.key,
            'key',
            'errBackdate',
          ),
        ),
      );
      final SalesInvoiceRow prevFy = await salesService.create(
        SalesDraft(
          date: DateTime(2025, 4, 1),
          partyId: ravi.id,
          lines: <SalesLineInput>[
            SalesLineInput(itemId: itemA.id, qtyMilli: 1000, rate: 10000),
          ],
        ),
      );
      expect(prevFy.invoiceNo, 'INV/2025-26/0001');

      // User role cannot backdate even 1 day.
      Session.current = staffUser;
      await expectLater(
        salesService.create(
          SalesDraft(
            date: currentClock.subtract(const Duration(days: 1)),
            partyId: ravi.id,
            lines: <SalesLineInput>[
              SalesLineInput(itemId: itemA.id, qtyMilli: 1000, rate: 10000),
            ],
          ),
        ),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.key,
            'key',
            'errBackdate',
          ),
        ),
      );

      // Save today (2026-12-17), then move clock backwards to 2026-12-10 -> clock guard triggers.
      await salesService.create(
        SalesDraft(
          date: currentClock,
          partyId: ravi.id,
          lines: <SalesLineInput>[
            SalesLineInput(itemId: itemA.id, qtyMilli: 1000, rate: 10000),
          ],
        ),
      );

      // Owner also allows first day of previous FY and rejects earlier date.
      Session.current = ownerUser;
      await expectLater(
        salesService.create(
          SalesDraft(
            date: DateTime(2025, 3, 31),
            partyId: ravi.id,
            lines: <SalesLineInput>[
              SalesLineInput(itemId: itemA.id, qtyMilli: 1000, rate: 10000),
            ],
          ),
        ),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.key,
            'key',
            'errBackdate',
          ),
        ),
      );
      final SalesInvoiceRow ownerPrevFy = await salesService.create(
        SalesDraft(
          date: DateTime(2025, 4, 1),
          partyId: ravi.id,
          lines: <SalesLineInput>[
            SalesLineInput(itemId: itemA.id, qtyMilli: 1000, rate: 10000),
          ],
        ),
      );
      expect(ownerPrevFy.invoiceNo, 'INV/2025-26/0002');

      currentClock = DateTime(2026, 12, 10);

      // User blocked even with confirmClockWarning: true.
      Session.current = staffUser;
      await expectLater(
        salesService.create(
          SalesDraft(
            date: currentClock,
            partyId: ravi.id,
            lines: <SalesLineInput>[
              SalesLineInput(itemId: itemA.id, qtyMilli: 1000, rate: 10000),
            ],
          ),
          confirmClockWarning: true,
        ),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.key,
            'key',
            'errClockWrong',
          ),
        ),
      );

      // Admin blocked without confirm, allowed with confirmClockWarning: true.
      Session.current = adminUser;
      await expectLater(
        salesService.create(
          SalesDraft(
            date: currentClock,
            partyId: ravi.id,
            lines: <SalesLineInput>[
              SalesLineInput(itemId: itemA.id, qtyMilli: 1000, rate: 10000),
            ],
          ),
        ),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.key,
            'key',
            'errClockWrong',
          ),
        ),
      );
      final SalesInvoiceRow adminConfirmed = await salesService.create(
        SalesDraft(
          date: currentClock,
          partyId: ravi.id,
          lines: <SalesLineInput>[
            SalesLineInput(itemId: itemA.id, qtyMilli: 1000, rate: 10000),
          ],
        ),
        confirmClockWarning: true,
      );
      expect(adminConfirmed.invoiceNo, 'INV/2026-27/0002');

      // Owner blocked without confirm, allowed with confirmClockWarning: true.
      Session.current = ownerUser;
      await expectLater(
        salesService.create(
          SalesDraft(
            date: currentClock,
            partyId: ravi.id,
            lines: <SalesLineInput>[
              SalesLineInput(itemId: itemA.id, qtyMilli: 1000, rate: 10000),
            ],
          ),
        ),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.key,
            'key',
            'errClockWrong',
          ),
        ),
      );
      final SalesInvoiceRow confirmed = await salesService.create(
        SalesDraft(
          date: currentClock,
          partyId: ravi.id,
          lines: <SalesLineInput>[
            SalesLineInput(itemId: itemA.id, qtyMilli: 1000, rate: 10000),
          ],
        ),
        confirmClockWarning: true,
      );
      expect(confirmed.invoiceNo, 'INV/2026-27/0003');
    },
  );

  test('cancel restores stock, keeps number and rows, stores reason in notes and audit', () async {
    await seedFixtures();
    final SalesService salesService = makeSalesService();

    final SalesInvoiceRow created = await salesService.create(
      SalesDraft(
        date: currentClock,
        partyId: ravi.id,
        lines: <SalesLineInput>[
          SalesLineInput(itemId: itemA.id, qtyMilli: 2000, rate: 10000),
        ],
        notes: 'Initial note',
      ),
    );
    expect((await itemRepo.findById(itemA.id))!.stockQtyMilli, 8000);

    await expectLater(
      salesService.cancel(created.id, '   '),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errReasonRequired',
        ),
      ),
    );
    await expectLater(
      salesService.cancel(created.id, 'R' * 201),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errReasonRequired',
        ),
      ),
    );

    await salesService.cancel(created.id, 'Customer returned');
    expect((await itemRepo.findById(itemA.id))!.stockQtyMilli, 10000);

    final SalesInvoiceRow? after = await salesRepo.findById(created.id);
    expect(after, isNotNull);
    expect(after!.invoiceNo, 'INV/2026-27/0001');
    expect(after.status, 'cancelled');
    expect(after.cancelledBy, adminUser.id);
    expect(after.cancelledAt, isNotNull);
    expect(after.notes, 'Initial note [Cancelled: Customer returned]');
    expect(await salesRepo.findLines(created.id), hasLength(1));

    final List<AuditLogRow> logs = await db.select(db.auditLog).get();
    final AuditLogRow cancelLog = logs.lastWhere(
      (AuditLogRow l) => l.action == 'sale_cancelled',
    );
    expect(
      jsonDecode(cancelLog.newJson!),
      containsPair('reason', 'Customer returned'),
    );

    // Cancelling an already cancelled invoice fails.
    await expectLater(
      salesService.cancel(created.id, 'Duplicate'),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errInvoiceCancelled',
        ),
      ),
    );
  });

  test('update edits quantity and stock, keeps number, writes old and new audit JSON', () async {
    await seedFixtures();
    final SalesService salesService = makeSalesService();

    final SalesInvoiceRow created = await salesService.create(
      SalesDraft(
        date: currentClock,
        partyId: ravi.id,
        lines: <SalesLineInput>[
          SalesLineInput(itemId: itemA.id, qtyMilli: 2000, rate: 10000),
        ],
        paymentMode: 'cash',
      ),
    );
    expect((await itemRepo.findById(itemA.id))!.stockQtyMilli, 8000);

    final SalesInvoiceRow updated = await salesService.update(
      created.id,
      SalesDraft(
        date: currentClock,
        partyId: meera.id,
        lines: <SalesLineInput>[
          SalesLineInput(itemId: itemA.id, qtyMilli: 3000, rate: 10000),
        ],
        paymentMode: 'card',
        notes: 'Updated party & qty',
      ),
    );
    expect(updated.invoiceNo, 'INV/2026-27/0001');
    expect(updated.partyId, meera.id);
    expect(updated.paymentMode, 'card');
    expect(updated.cgstTotal, 0);
    expect(updated.igstTotal, 5400);
    expect(updated.grandTotal, 35400);
    expect(updated.createdBy, created.createdBy);
    expect(updated.createdAt, created.createdAt);
    expect((await itemRepo.findById(itemA.id))!.stockQtyMilli, 7000);

    final List<AuditLogRow> logs = await db.select(db.auditLog).get();
    final AuditLogRow editLog = logs.lastWhere(
      (AuditLogRow l) => l.action == 'sale_updated',
    );
    expect(jsonDecode(editLog.oldJson!), containsPair('grand_total', 23600));
    expect(jsonDecode(editLog.newJson!), containsPair('grand_total', 35400));
  });

  test('update rejects other FY, cancelled invoice, stock shortage rollback, and preserves old snapshot on item price change', () async {
    await seedFixtures();
    final SalesService salesService = makeSalesService();

    final SalesInvoiceRow inv = await salesService.create(
      SalesDraft(
        date: currentClock,
        partyId: ravi.id,
        lines: <SalesLineInput>[
          SalesLineInput(itemId: itemA.id, qtyMilli: 2000, rate: 10000),
        ],
      ),
    );

    // Changing item price later leaves saved invoice lines unchanged.
    await itemService.update(
      itemA.id,
      const ItemInput(
        name: 'T-A',
        code: 'TA',
        hsn: '1234',
        unit: 'Nos',
        purchasePrice: 6000,
        sellingPrice: 15000,
        mrp: 15000,
        taxRateId: 3,
      ),
    );
    final SalesInvoiceItemRow savedLine = (await salesRepo.findLines(inv.id))
        .first;
    expect(savedLine.rate, 10000);
    expect(savedLine.costPrice, 5000);

    // Edit into previous FY (2025-26 when invoice is in 2026-27) fails.
    await expectLater(
      salesService.update(
        inv.id,
        SalesDraft(
          date: DateTime(2026, 3, 31),
          partyId: ravi.id,
          lines: <SalesLineInput>[
            SalesLineInput(itemId: itemA.id, qtyMilli: 2000, rate: 10000),
          ],
        ),
      ),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errDateOtherYear',
        ),
      ),
    );

    // Edit asking for 11 units (only 10 total stock exists even after reversal) rolls back completely.
    await expectLater(
      salesService.update(
        inv.id,
        SalesDraft(
          date: currentClock,
          partyId: ravi.id,
          lines: <SalesLineInput>[
            SalesLineInput(itemId: itemA.id, qtyMilli: 11000, rate: 10000),
          ],
        ),
      ),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errNotEnoughStock',
        ),
      ),
    );
    expect((await itemRepo.findById(itemA.id))!.stockQtyMilli, 8000);
    expect((await salesRepo.findLines(inv.id)).first.qtyMilli, 2000);
    expect((await salesRepo.findById(inv.id))!.grandTotal, 23600);

    // User role cannot update or cancel.
    Session.current = staffUser;
    await expectLater(
      salesService.update(
        inv.id,
        SalesDraft(
          date: currentClock,
          partyId: ravi.id,
          lines: <SalesLineInput>[
            SalesLineInput(itemId: itemA.id, qtyMilli: 1000, rate: 10000),
          ],
        ),
      ),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errNotAllowed',
        ),
      ),
    );
    await expectLater(
      salesService.cancel(inv.id, 'Not allowed'),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errNotAllowed',
        ),
      ),
    );

    // Cancelled invoice cannot be edited either.
    Session.current = adminUser;
    await salesService.cancel(inv.id, 'Done');
    await expectLater(
      salesService.update(
        inv.id,
        SalesDraft(
          date: currentClock,
          partyId: ravi.id,
          lines: <SalesLineInput>[
            SalesLineInput(itemId: itemA.id, qtyMilli: 1000, rate: 10000),
          ],
        ),
      ),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errInvoiceCancelled',
        ),
      ),
    );
  });

  test('get returns InvoiceDetail, handles multi-item invoice, and rejects missing invoice', () async {
    await seedFixtures();
    final SalesService salesService = makeSalesService();

    final SalesInvoiceRow created = await salesService.create(
      SalesDraft(
        date: currentClock,
        partyId: ravi.id,
        lines: <SalesLineInput>[
          SalesLineInput(itemId: itemA.id, qtyMilli: 1000, rate: 10000),
          SalesLineInput(itemId: itemB.id, qtyMilli: 2000, rate: 25050),
          SalesLineInput(itemId: itemC.id, qtyMilli: 3000, rate: 1000),
          SalesLineInput(itemId: itemD.id, qtyMilli: 1500, rate: 9999),
        ],
        notes: 'Multi-item',
      ),
    );

    final InvoiceDetail detail = await salesService.get(created.id);
    expect(detail.invoice.id, created.id);
    expect(detail.party.id, ravi.id);
    expect(detail.lines, hasLength(4));
    expect(detail.lines[0].itemName, 'T-A');
    expect(detail.lines[1].itemName, 'T-B');
    expect(detail.lines[2].itemName, 'T-C');
    expect(detail.lines[3].itemName, 'T-D');

    await expectLater(
      salesService.get(99999),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errInvoiceNotFound',
        ),
      ),
    );

    // User role has viewSalesRegister.
    Session.current = staffUser;
    expect(
      (await salesService.get(created.id)).invoice.invoiceNo,
      'INV/2026-27/0001',
    );

    Session.current = null;
    await expectLater(
      salesService.get(created.id),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errNotAllowed',
        ),
      ),
    );
  });

  test('list filters by date range, status, LIKE-escaped search, order, and joins party metadata', () async {
    await seedFixtures();
    final PartyRow pctCust = await partyService.create(
      const PartyInput(type: 'customer', name: '50% Mart', stateCode: '32'),
    );
    final PartyRow decCust = await partyService.create(
      const PartyInput(type: 'customer', name: '500 Store', stateCode: '32'),
    );
    final SalesService salesService = makeSalesService();

    final SalesInvoiceRow older = await salesService.create(
      SalesDraft(
        date: DateTime(2026, 12, 10),
        partyId: pctCust.id,
        lines: <SalesLineInput>[
          SalesLineInput(itemId: itemA.id, qtyMilli: 1000, rate: 10000),
        ],
      ),
    );
    final SalesInvoiceRow middle = await salesService.create(
      SalesDraft(
        date: DateTime(2026, 12, 15),
        partyId: meera.id,
        lines: <SalesLineInput>[
          SalesLineInput(itemId: itemB.id, qtyMilli: 1000, rate: 25050),
        ],
      ),
    );
    final SalesInvoiceRow newest = await salesService.create(
      SalesDraft(
        date: DateTime(2026, 12, 17),
        partyId: decCust.id,
        lines: <SalesLineInput>[
          SalesLineInput(itemId: itemC.id, qtyMilli: 1000, rate: 1000),
        ],
      ),
    );
    await salesService.cancel(middle.id, 'Customer cancelled');

    // Default order: newest first (date desc, id desc).
    Session.current = staffUser;
    final List<InvoiceListRow> all = await salesService.list();
    expect(all.map((InvoiceListRow r) => r.invoice.id).toList(), <int>[
      newest.id,
      middle.id,
      older.id,
    ]);
    expect(all[1].partyName, 'Meera Traders');
    expect(all[1].partyGstin, '33AAAAA0000A1Z5');

    // Date range filter (inclusive).
    final List<InvoiceListRow> ranged = await salesService.list(
      from: '2026-12-15',
      to: '2026-12-15',
    );
    expect(ranged.map((InvoiceListRow r) => r.invoice.id).toList(), <int>[
      middle.id,
    ]);

    // Status filter.
    expect(
      (await salesService.list(status: 'cancelled'))
          .map((InvoiceListRow r) => r.invoice.id),
      <int>[middle.id],
    );
    expect(
      (await salesService.list(status: 'active'))
          .map((InvoiceListRow r) => r.invoice.id),
      <int>[newest.id, older.id],
    );

    // Search by customer name and invoice number, plus LIKE escaping for '50%'.
    expect(
      (await salesService.list(search: 'meera'))
          .map((InvoiceListRow r) => r.invoice.id),
      <int>[middle.id],
    );
    expect(
      (await salesService.list(search: '0003'))
          .map((InvoiceListRow r) => r.invoice.id),
      <int>[newest.id],
    );
    expect(
      (await salesService.list(search: '50%'))
          .map((InvoiceListRow r) => r.invoice.id),
      <int>[older.id],
    );

    // Limit works cleanly.
    expect(await salesService.list(limit: 2), hasLength(2));
  });

  test('a 200-line invoice saves and deducts stock accurately', () async {
    await seedFixtures();
    final SalesService salesService = makeSalesService();

    final List<SalesLineInput> lines = List<SalesLineInput>.generate(
      200,
      (_) => SalesLineInput(itemId: itemC.id, qtyMilli: 100, rate: 1000),
    );
    final SalesInvoiceRow inv = await salesService.create(
      SalesDraft(date: currentClock, partyId: ravi.id, lines: lines),
    );

    final InvoiceDetail detail = await salesService.get(inv.id);
    expect(detail.lines, hasLength(200));
    expect((await itemRepo.findById(itemC.id))!.stockQtyMilli, 80000);
  });

  test('every public SalesService method enforces permissions for owner, admin, user, and null session', () async {
    await seedFixtures();
    final SalesService salesService = makeSalesService();

    SalesDraft draft({int qtyMilli = 1000}) => SalesDraft(
      date: currentClock,
      partyId: ravi.id,
      lines: <SalesLineInput>[
        SalesLineInput(itemId: itemA.id, qtyMilli: qtyMilli, rate: 10000),
      ],
    );

    // Unauthenticated session denied everywhere.
    Session.current = null;
    for (final Future<Object?> Function() call in <Future<Object?> Function()>[
      () => salesService.preview(draft()),
      () => salesService.create(draft()),
      () => salesService.update(1, draft()),
      () => salesService.cancel(1, 'Reason'),
      () => salesService.get(1),
      () => salesService.list(),
    ]) {
      await expectLater(
        call(),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.key,
            'key',
            'errNotAllowed',
          ),
        ),
      );
    }

    // Owner: allowed on preview, create, get, list, update, cancel.
    Session.current = ownerUser;
    await salesService.preview(draft());
    final SalesInvoiceRow ownerInv = await salesService.create(draft());
    await salesService.get(ownerInv.id);
    await salesService.list();
    await salesService.update(ownerInv.id, draft(qtyMilli: 2000));
    await salesService.cancel(ownerInv.id, 'Owner void');

    // Admin: allowed on preview, create, get, list, update, cancel.
    Session.current = adminUser;
    await salesService.preview(draft());
    final SalesInvoiceRow adminInv = await salesService.create(draft());
    await salesService.get(adminInv.id);
    await salesService.list();
    await salesService.update(adminInv.id, draft(qtyMilli: 2000));
    await salesService.cancel(adminInv.id, 'Admin void');

    // User: allowed on preview, create, get, list; denied on update, cancel.
    Session.current = staffUser;
    await salesService.preview(draft());
    final SalesInvoiceRow userInv = await salesService.create(draft());
    await salesService.get(userInv.id);
    await salesService.list();
    await expectLater(
      salesService.update(userInv.id, draft(qtyMilli: 2000)),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errNotAllowed',
        ),
      ),
    );
    await expectLater(
      salesService.cancel(userInv.id, 'Staff void'),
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
