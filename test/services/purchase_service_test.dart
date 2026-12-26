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
import 'package:axial_billing/data/repositories/purchase_repository.dart';
import 'package:axial_billing/data/repositories/settings_repository.dart';
import 'package:axial_billing/data/repositories/stock_repository.dart';
import 'package:axial_billing/data/repositories/tax_rate_repository.dart';
import 'package:axial_billing/services/audit_service.dart';
import 'package:axial_billing/services/company_service.dart';
import 'package:axial_billing/services/item_service.dart';
import 'package:axial_billing/services/number_series_service.dart';
import 'package:axial_billing/services/party_service.dart';
import 'package:axial_billing/services/purchase_service.dart';
import 'package:axial_billing/services/settings_service.dart';
import 'package:axial_billing/services/stock_service.dart';
import 'package:axial_billing/services/tax_service.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

class _ThrowingAuditService extends AuditService {
  _ThrowingAuditService(super.db, {super.currentUserId});

  bool failOnPurchaseCreated = false;

  @override
  Future<void> log(
    String action,
    String entity,
    int? entityId, {
    String? oldJson,
    String? newJson,
  }) async {
    if (failOnPurchaseCreated && action == 'purchase_created') {
      throw StateError('Simulated audit failure');
    }
    await super.log(
      action,
      entity,
      entityId,
      oldJson: oldJson,
      newJson: newJson,
    );
  }
}

void main() {
  late AppDatabase db;
  late CompanyService companyService;
  late SettingsService settingsService;
  late StockService stockService;
  late ItemService itemService;
  late PartyService partyService;
  late NumberSeriesService numberSeriesService;
  late _ThrowingAuditService auditService;
  late PurchaseRepository purchaseRepo;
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
  late PartyRow keralaSupplies;
  late PartyRow tnSupplier;
  late PartyRow raviCustomer;

  PurchaseService makePurchaseService() => PurchaseService(
    db,
    stockService,
    numberSeriesService,
    auditService,
    const TaxService(),
    settingsService,
    companyService,
    clock: () => currentClock,
  );

  Future<void> seedFixtures() async {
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

    itemA = await itemService.create(
      const ItemInput(
        name: 'T-A',
        code: 'TA',
        hsn: '1234',
        unit: 'Nos',
        purchasePrice: 4000,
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

    keralaSupplies = await partyService.create(
      const PartyInput(
        type: 'supplier',
        name: 'Kerala Supplies',
        stateCode: '32',
        gstin: '32BBBBB1111B1Z6',
      ),
    );
    tnSupplier = await partyService.create(
      const PartyInput(
        type: 'both',
        name: 'TN Wholesale',
        stateCode: '33',
        gstin: '33BBBBB1111B1Z5',
      ),
    );
    raviCustomer = await partyService.create(
      const PartyInput(type: 'customer', name: 'Ravi', stateCode: '32'),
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
    purchaseRepo = PurchaseRepository(db);
    auditService = _ThrowingAuditService(
      db,
      currentUserId: () => Session.current?.id,
    );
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

  test('purchase 5 units at 50 + 18% same state, IGST other state, numbering, FY reset, and preview equals create', () async {
    await seedFixtures();
    final PurchaseService service = makePurchaseService();

    final PurchaseDraft draft1 = PurchaseDraft(
      date: currentClock,
      supplierId: keralaSupplies.id,
      supplierInvoiceNo: 'SUP-001',
      lines: <PurchaseLineInput>[
        PurchaseLineInput(itemId: itemA.id, qtyMilli: 5000, rate: 5000),
      ],
      updateItemPrices: false,
    );

    final PurchasePreview preview = await service.preview(draft1);
    expect(preview.totals.taxableTotal, 25000);
    expect(preview.totals.cgst, 2250);
    expect(preview.totals.sgst, 2250);
    expect(preview.totals.igst, 0);
    expect(preview.totals.grandTotal, 29500);

    // preview succeeds without supplier or supplierInvoiceNo.
    final PurchasePreview anonPreview = await service.preview(
      PurchaseDraft(
        date: currentClock,
        lines: <PurchaseLineInput>[
          PurchaseLineInput(itemId: itemA.id, qtyMilli: 5000, rate: 5000),
        ],
      ),
    );
    expect(anonPreview.totals.grandTotal, 29500);

    final PurchaseInvoiceRow pur1 = await service.create(draft1);
    expect(pur1.entryNo, 'PUR/2026-27/0001');
    expect(pur1.taxableTotal, 25000);
    expect(pur1.cgstTotal, 2250);
    expect(pur1.sgstTotal, 2250);
    expect(pur1.igstTotal, 0);
    expect(pur1.grandTotal, 29500);
    expect((await itemRepo.findById(itemA.id))!.stockQtyMilli, 15000);
    expect((await itemRepo.findById(itemA.id))!.purchasePrice, 4000);

    // Other-state supplier gives IGST 4500 and ends entry_no 0002.
    final PurchaseInvoiceRow pur2 = await service.create(
      PurchaseDraft(
        date: currentClock,
        supplierId: tnSupplier.id,
        supplierInvoiceNo: 'TN-002',
        lines: <PurchaseLineInput>[
          PurchaseLineInput(itemId: itemA.id, qtyMilli: 5000, rate: 5000),
        ],
        updateItemPrices: false,
      ),
    );
    expect(pur2.entryNo, 'PUR/2026-27/0002');
    expect(pur2.cgstTotal, 0);
    expect(pur2.sgstTotal, 0);
    expect(pur2.igstTotal, 4500);
    expect(pur2.grandTotal, 29500);

    // Next financial year April resets counter to 0001 of 2027-28.
    currentClock = DateTime(2027, 4, 2, 11, 0);
    final PurchaseInvoiceRow nextFy = await service.create(
      PurchaseDraft(
        date: currentClock,
        supplierId: keralaSupplies.id,
        supplierInvoiceNo: 'FY-27',
        lines: <PurchaseLineInput>[
          PurchaseLineInput(itemId: itemC.id, qtyMilli: 1000, rate: 500),
        ],
        updateItemPrices: false,
      ),
    );
    expect(nextFy.entryNo, 'PUR/2027-28/0001');
  });

  test('updateItemPrices updates cost with exclusive, inclusive, discount, and last-line rule, writing audit entries', () async {
    await seedFixtures();
    final PurchaseService service = makePurchaseService();

    // T-A starts at Rs 40 (4000); purchase at Rs 50 -> updates to 5000 and writes audit.
    await service.create(
      PurchaseDraft(
        date: currentClock,
        supplierId: keralaSupplies.id,
        supplierInvoiceNo: 'COST-1',
        lines: <PurchaseLineInput>[
          PurchaseLineInput(itemId: itemA.id, qtyMilli: 5000, rate: 5000),
        ],
        updateItemPrices: true,
      ),
    );
    expect((await itemRepo.findById(itemA.id))!.purchasePrice, 5000);
    final List<AuditLogRow> costAudits = (await db.select(db.auditLog).get())
        .where((AuditLogRow l) => l.action == 'item_cost_updated')
        .toList();
    expect(costAudits, hasLength(1));
    expect(
      jsonDecode(costAudits.first.oldJson!),
      containsPair('purchase_price', 4000),
    );
    expect(
      jsonDecode(costAudits.first.newJson!),
      containsPair('purchase_price', 5000),
    );

    // Discount example (exclusive): qty 4, rate 5000, 10% discount -> unit cost 4500.
    // Duplicate item on two lines uses the LAST line (6000 over 4500).
    await service.create(
      PurchaseDraft(
        date: currentClock,
        supplierId: keralaSupplies.id,
        supplierInvoiceNo: 'COST-2',
        lines: <PurchaseLineInput>[
          PurchaseLineInput(
            itemId: itemA.id,
            qtyMilli: 4000,
            rate: 5000,
            discountValue: 1000,
          ),
          PurchaseLineInput(itemId: itemB.id, qtyMilli: 1000, rate: 6000),
          PurchaseLineInput(itemId: itemB.id, qtyMilli: 1000, rate: 7500),
        ],
        updateItemPrices: true,
      ),
    );
    expect((await itemRepo.findById(itemA.id))!.purchasePrice, 4500);
    expect((await itemRepo.findById(itemB.id))!.purchasePrice, 7500);

    // Inclusive example: qty 2, rate 11800, 18% inclusive -> unit cost 10000.
    await settingsService.set('prices_include_tax', '1');
    await service.create(
      PurchaseDraft(
        date: currentClock,
        supplierId: keralaSupplies.id,
        supplierInvoiceNo: 'COST-3',
        lines: <PurchaseLineInput>[
          PurchaseLineInput(itemId: itemA.id, qtyMilli: 2000, rate: 11800),
        ],
        updateItemPrices: true,
      ),
    );
    expect((await itemRepo.findById(itemA.id))!.purchasePrice, 10000);
  });

  test('validates supplier, supplier invoice no, inactive item, missing company, rollback on AuditService throw, and 200 lines', () async {
    final PurchaseService noCompanyService = makePurchaseService();
    await expectLater(
      noCompanyService.create(
        PurchaseDraft(
          date: currentClock,
          supplierId: 1,
          supplierInvoiceNo: 'S1',
          lines: const <PurchaseLineInput>[
            PurchaseLineInput(itemId: 1, qtyMilli: 1000, rate: 500),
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
    final PurchaseService service = makePurchaseService();

    // Customer-only party rejected.
    await expectLater(
      service.create(
        PurchaseDraft(
          date: currentClock,
          supplierId: raviCustomer.id,
          supplierInvoiceNo: 'S1',
          lines: <PurchaseLineInput>[
            PurchaseLineInput(itemId: itemA.id, qtyMilli: 1000, rate: 5000),
          ],
        ),
      ),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errPartyNotSupplier',
        ),
      ),
    );

    // Empty or > 30 char supplier invoice rejected.
    for (final String badInv in <String>['   ', 'I' * 31]) {
      await expectLater(
        service.create(
          PurchaseDraft(
            date: currentClock,
            supplierId: keralaSupplies.id,
            supplierInvoiceNo: badInv,
            lines: <PurchaseLineInput>[
              PurchaseLineInput(itemId: itemA.id, qtyMilli: 1000, rate: 5000),
            ],
          ),
        ),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.key,
            'key',
            'errSupplierInvoiceRequired',
          ),
        ),
      );
    }

    // Inactive supplier / inactive item rejected.
    await partyService.setActive(tnSupplier.id, false);
    await expectLater(
      service.create(
        PurchaseDraft(
          date: currentClock,
          supplierId: tnSupplier.id,
          supplierInvoiceNo: 'S1',
          lines: <PurchaseLineInput>[
            PurchaseLineInput(itemId: itemA.id, qtyMilli: 1000, rate: 5000),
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
    await itemService.setActive(itemB.id, false);
    await expectLater(
      service.create(
        PurchaseDraft(
          date: currentClock,
          supplierId: keralaSupplies.id,
          supplierInvoiceNo: 'S1',
          lines: <PurchaseLineInput>[
            PurchaseLineInput(itemId: itemB.id, qtyMilli: 1000, rate: 5000),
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

    // Rollback: AuditService throws during create -> number, stock, and item price unchanged.
    auditService.failOnPurchaseCreated = true;
    await expectLater(
      service.create(
        PurchaseDraft(
          date: currentClock,
          supplierId: keralaSupplies.id,
          supplierInvoiceNo: 'FAIL-1',
          lines: <PurchaseLineInput>[
            PurchaseLineInput(itemId: itemA.id, qtyMilli: 5000, rate: 5000),
          ],
          updateItemPrices: true,
        ),
      ),
      throwsStateError,
    );
    auditService.failOnPurchaseCreated = false;
    expect((await itemRepo.findById(itemA.id))!.stockQtyMilli, 10000);
    expect((await itemRepo.findById(itemA.id))!.purchasePrice, 4000);
    expect(await db.select(db.purchaseInvoices).get(), isEmpty);

    // Next valid save still gets PUR/2026-27/0001; 200 lines save.
    final List<PurchaseLineInput> lines200 = List<PurchaseLineInput>.generate(
      200,
      (_) => PurchaseLineInput(itemId: itemC.id, qtyMilli: 100, rate: 500),
    );
    final PurchaseInvoiceRow p200 = await service.create(
      PurchaseDraft(
        date: currentClock,
        supplierId: keralaSupplies.id,
        supplierInvoiceNo: 'B200',
        lines: lines200,
        updateItemPrices: false,
      ),
    );
    expect(p200.entryNo, 'PUR/2026-27/0001');
    expect(await purchaseRepo.findLines(p200.id), hasLength(200));
    expect((await itemRepo.findById(itemC.id))!.stockQtyMilli, 120000);
  });

  test('date rules per role, clock guard with/without confirmation, and User purchase_by_user permission', () async {
    await seedFixtures();
    final PurchaseService service = makePurchaseService();

    // User denied when purchase_by_user is 0, allowed when 1.
    Session.current = staffUser;
    await expectLater(
      service.create(
        PurchaseDraft(
          date: currentClock,
          supplierId: keralaSupplies.id,
          supplierInvoiceNo: 'USR-1',
          lines: <PurchaseLineInput>[
            PurchaseLineInput(itemId: itemA.id, qtyMilli: 1000, rate: 5000),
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

    Session.current = adminUser;
    await settingsService.set('purchase_by_user', '1');
    Session.current = staffUser;
    // User cannot backdate even 1 day.
    await expectLater(
      service.create(
        PurchaseDraft(
          date: currentClock.subtract(const Duration(days: 1)),
          supplierId: keralaSupplies.id,
          supplierInvoiceNo: 'USR-BD',
          lines: <PurchaseLineInput>[
            PurchaseLineInput(itemId: itemA.id, qtyMilli: 1000, rate: 5000),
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
    final PurchaseInvoiceRow byUser = await service.create(
      PurchaseDraft(
        date: currentClock,
        supplierId: keralaSupplies.id,
        supplierInvoiceNo: 'USR-1',
        lines: <PurchaseLineInput>[
          PurchaseLineInput(itemId: itemA.id, qtyMilli: 1000, rate: 5000),
        ],
        updateItemPrices: false,
      ),
    );
    expect(byUser.entryNo, 'PUR/2026-27/0001');

    // Move clock backwards -> clock guard blocks User (even confirm=true), blocks Admin without confirm, allows Admin/Owner with confirm.
    currentClock = DateTime(2026, 12, 10);
    await expectLater(
      service.create(
        PurchaseDraft(
          date: currentClock,
          supplierId: keralaSupplies.id,
          supplierInvoiceNo: 'CLK-1',
          lines: <PurchaseLineInput>[
            PurchaseLineInput(itemId: itemA.id, qtyMilli: 1000, rate: 5000),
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

    Session.current = ownerUser;
    await expectLater(
      service.create(
        PurchaseDraft(
          date: currentClock,
          supplierId: keralaSupplies.id,
          supplierInvoiceNo: 'CLK-2',
          lines: <PurchaseLineInput>[
            PurchaseLineInput(itemId: itemA.id, qtyMilli: 1000, rate: 5000),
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
    final PurchaseInvoiceRow confirmed = await service.create(
      PurchaseDraft(
        date: currentClock,
        supplierId: keralaSupplies.id,
        supplierInvoiceNo: 'CLK-2',
        lines: <PurchaseLineInput>[
          PurchaseLineInput(itemId: itemA.id, qtyMilli: 1000, rate: 5000),
        ],
      ),
      confirmClockWarning: true,
    );
    expect(confirmed.entryNo, 'PUR/2026-27/0002');
  });

  test('cancel with stock intact reduces stock, keeps number, updates notes/audit; empty reason or already cancelled fails', () async {
    await seedFixtures();
    final PurchaseService service = makePurchaseService();

    final PurchaseInvoiceRow created = await service.create(
      PurchaseDraft(
        date: currentClock,
        supplierId: keralaSupplies.id,
        supplierInvoiceNo: 'CAN-1',
        lines: <PurchaseLineInput>[
          PurchaseLineInput(itemId: itemA.id, qtyMilli: 5000, rate: 5000),
        ],
        updateItemPrices: true,
        notes: 'Initial note',
      ),
    );
    expect((await itemRepo.findById(itemA.id))!.stockQtyMilli, 15000);
    expect((await itemRepo.findById(itemA.id))!.purchasePrice, 5000);

    await expectLater(
      service.cancel(created.id, '   '),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errReasonRequired',
        ),
      ),
    );

    await service.cancel(created.id, 'Damaged lot');
    expect((await itemRepo.findById(itemA.id))!.stockQtyMilli, 10000);
    // Cancel does not revert item prices.
    expect((await itemRepo.findById(itemA.id))!.purchasePrice, 5000);

    final PurchaseInvoiceRow after = (await purchaseRepo.findById(created.id))!;
    expect(after.entryNo, 'PUR/2026-27/0001');
    expect(after.status, 'cancelled');
    expect(after.cancelledBy, adminUser.id);
    expect(after.notes, 'Initial note [Cancelled: Damaged lot]');

    final AuditLogRow cancelAudit = (await db.select(db.auditLog).get())
        .lastWhere((AuditLogRow l) => l.action == 'purchase_cancelled');
    expect(
      jsonDecode(cancelAudit.newJson!),
      containsPair('reason', 'Damaged lot'),
    );

    await expectLater(
      service.cancel(created.id, 'Again'),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errInvoiceCancelled',
        ),
      ),
    );
  });

  test('cancel after goods sold fails with errCancelStockSold (including summed duplicate lines); allow_negative_stock lets cancel through', () async {
    await seedFixtures();
    final PurchaseService service = makePurchaseService();

    // Opening T-A = 10; purchase 5 -> 15; simulate sale of 12 -> 3 remaining.
    final PurchaseInvoiceRow p1 = await service.create(
      PurchaseDraft(
        date: currentClock,
        supplierId: keralaSupplies.id,
        supplierInvoiceNo: 'SOLD-1',
        lines: <PurchaseLineInput>[
          PurchaseLineInput(itemId: itemA.id, qtyMilli: 5000, rate: 5000),
        ],
        updateItemPrices: false,
      ),
    );
    await stockService.applyMovement(
      itemId: itemA.id,
      date: '2026-12-17',
      qtyOutMilli: 12000,
      refType: 'sale',
      refId: 99,
    );
    expect((await itemRepo.findById(itemA.id))!.stockQtyMilli, 3000);

    await expectLater(
      service.cancel(p1.id, 'Try cancel'),
      throwsA(
        isA<AppException>()
            .having((AppException e) => e.key, 'key', 'errCancelStockSold')
            .having((AppException e) => e.params['item'], 'item', 'T-A'),
      ),
    );
    expect((await itemRepo.findById(itemA.id))!.stockQtyMilli, 3000);
    expect((await purchaseRepo.findById(p1.id))!.status, 'active');

    // Duplicate lines summed: T-B opening 20, purchase 3 + 4 = 27, sell 21 -> 6 remaining (< 7 needed).
    final PurchaseInvoiceRow dupLines = await service.create(
      PurchaseDraft(
        date: currentClock,
        supplierId: keralaSupplies.id,
        supplierInvoiceNo: 'DUP-1',
        lines: <PurchaseLineInput>[
          PurchaseLineInput(itemId: itemB.id, qtyMilli: 3000, rate: 20000),
          PurchaseLineInput(itemId: itemB.id, qtyMilli: 4000, rate: 20000),
        ],
        updateItemPrices: false,
      ),
    );
    await stockService.applyMovement(
      itemId: itemB.id,
      date: '2026-12-17',
      qtyOutMilli: 21000,
      refType: 'sale',
      refId: 100,
    );
    await expectLater(
      service.cancel(dupLines.id, 'Need 7, have 6'),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errCancelStockSold',
        ),
      ),
    );

    // Turning allow_negative_stock on lets cancel through.
    await settingsService.set('allow_negative_stock', '1');
    await service.cancel(p1.id, 'Allowed negative');
    expect((await itemRepo.findById(itemA.id))!.stockQtyMilli, -2000);
    expect((await purchaseRepo.findById(p1.id))!.status, 'cancelled');
  });

  test('edit 5 to 8 raises stock +3, keeps entry no, writes old/new audit JSON, and never changes item prices', () async {
    await seedFixtures();
    final PurchaseService service = makePurchaseService();

    final PurchaseInvoiceRow created = await service.create(
      PurchaseDraft(
        date: currentClock,
        supplierId: keralaSupplies.id,
        supplierInvoiceNo: 'ED-1',
        lines: <PurchaseLineInput>[
          PurchaseLineInput(itemId: itemA.id, qtyMilli: 5000, rate: 5000),
        ],
        updateItemPrices: false,
      ),
    );
    expect((await itemRepo.findById(itemA.id))!.stockQtyMilli, 15000);
    expect((await itemRepo.findById(itemA.id))!.purchasePrice, 4000);

    final PurchaseInvoiceRow updated = await service.update(
      created.id,
      PurchaseDraft(
        date: currentClock,
        supplierId: tnSupplier.id,
        supplierInvoiceNo: 'ED-1-REV',
        lines: <PurchaseLineInput>[
          PurchaseLineInput(itemId: itemA.id, qtyMilli: 8000, rate: 6000),
        ],
        updateItemPrices: true, // Ignored on edit!
        notes: 'Updated qty',
      ),
    );
    expect(updated.entryNo, 'PUR/2026-27/0001');
    expect(updated.createdBy, created.createdBy);
    expect(updated.createdAt, created.createdAt);
    expect(updated.igstTotal, 8640);
    expect((await itemRepo.findById(itemA.id))!.stockQtyMilli, 18000);
    // Editing never changes item purchase prices even when updateItemPrices is true.
    expect((await itemRepo.findById(itemA.id))!.purchasePrice, 4000);

    final AuditLogRow editAudit = (await db.select(db.auditLog).get())
        .lastWhere((AuditLogRow l) => l.action == 'purchase_updated');
    expect(jsonDecode(editAudit.oldJson!), containsPair('grand_total', 29500));
    expect(jsonDecode(editAudit.newJson!), containsPair('grand_total', 56600));
  });

  test('edit to 1 when stock would go negative fails completely, and edit to another FY or cancelled purchase fails', () async {
    await seedFixtures();
    final PurchaseService service = makePurchaseService();

    // T-A opening 10 + purchase 5 = 15. Sell 13 -> remaining stock 2.
    // Reversing old 5 temporarily hits -3, editing to 4 ends at +1 (allowed!), editing to 1 ends at -2 (fails!).
    final PurchaseInvoiceRow pur = await service.create(
      PurchaseDraft(
        date: currentClock,
        supplierId: keralaSupplies.id,
        supplierInvoiceNo: 'ED-STK',
        lines: <PurchaseLineInput>[
          PurchaseLineInput(itemId: itemA.id, qtyMilli: 5000, rate: 5000),
        ],
        updateItemPrices: false,
      ),
    );
    await stockService.applyMovement(
      itemId: itemA.id,
      date: '2026-12-17',
      qtyOutMilli: 13000,
      refType: 'sale',
      refId: 50,
    );
    expect((await itemRepo.findById(itemA.id))!.stockQtyMilli, 2000);

    // Edit 5 -> 4 succeeds because final stock = 2 - 5 + 4 = +1 (even though midpoint was -3).
    await service.update(
      pur.id,
      PurchaseDraft(
        date: currentClock,
        supplierId: keralaSupplies.id,
        supplierInvoiceNo: 'ED-STK',
        lines: <PurchaseLineInput>[
          PurchaseLineInput(itemId: itemA.id, qtyMilli: 4000, rate: 5000),
        ],
      ),
    );
    expect((await itemRepo.findById(itemA.id))!.stockQtyMilli, 1000);

    // Edit 4 -> 1 would leave 1 - 4 + 1 = -2 -> fails completely with errEditStockSold and rolls back!
    await expectLater(
      service.update(
        pur.id,
        PurchaseDraft(
          date: currentClock,
          supplierId: keralaSupplies.id,
          supplierInvoiceNo: 'ED-FAIL',
          lines: <PurchaseLineInput>[
            PurchaseLineInput(itemId: itemA.id, qtyMilli: 1000, rate: 5000),
          ],
        ),
      ),
      throwsA(
        isA<AppException>()
            .having((AppException e) => e.key, 'key', 'errEditStockSold')
            .having((AppException e) => e.params['item'], 'item', 'T-A'),
      ),
    );
    expect((await itemRepo.findById(itemA.id))!.stockQtyMilli, 1000);
    expect((await purchaseRepo.findById(pur.id))!.supplierInvoiceNo, 'ED-STK');

    // Other FY rejected.
    await expectLater(
      service.update(
        pur.id,
        PurchaseDraft(
          date: DateTime(2026, 3, 31),
          supplierId: keralaSupplies.id,
          supplierInvoiceNo: 'ED-FY',
          lines: <PurchaseLineInput>[
            PurchaseLineInput(itemId: itemA.id, qtyMilli: 4000, rate: 5000),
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

    // Cancelled purchase cannot be edited.
    await stockService.applyMovement(
      itemId: itemA.id,
      date: '2026-12-17',
      qtyInMilli: 5000,
      refType: 'adjust',
      note: 'Restock',
    );
    await service.cancel(pur.id, 'Cancel before edit');
    await expectLater(
      service.update(
        pur.id,
        PurchaseDraft(
          date: currentClock,
          supplierId: keralaSupplies.id,
          supplierInvoiceNo: 'ED-CAN',
          lines: <PurchaseLineInput>[
            PurchaseLineInput(itemId: itemA.id, qtyMilli: 4000, rate: 5000),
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

  test('supplierInvoiceExists checks active case-insensitive duplicates with exceptId, and ignores cancelled', () async {
    await seedFixtures();
    final PurchaseService service = makePurchaseService();

    final PurchaseInvoiceRow p1 = await service.create(
      PurchaseDraft(
        date: currentClock,
        supplierId: keralaSupplies.id,
        supplierInvoiceNo: 'INV-AB-12',
        lines: <PurchaseLineInput>[
          PurchaseLineInput(itemId: itemA.id, qtyMilli: 1000, rate: 5000),
        ],
        updateItemPrices: false,
      ),
    );

    expect(
      await service.supplierInvoiceExists(keralaSupplies.id, ' inv-ab-12 '),
      isTrue,
    );
    expect(
      await service.supplierInvoiceExists(
        keralaSupplies.id,
        'INV-AB-12',
        exceptId: p1.id,
      ),
      isFalse,
    );
    expect(
      await service.supplierInvoiceExists(tnSupplier.id, 'INV-AB-12'),
      isFalse,
    );

    await service.cancel(p1.id, 'Cancelled');
    expect(
      await service.supplierInvoiceExists(keralaSupplies.id, 'inv-ab-12'),
      isFalse,
    );
  });

  test('get and list filter by date range, status, LIKE-escaped search across entry/supplier/inv no, newest first', () async {
    await seedFixtures();
    final PartyRow pctSupplier = await partyService.create(
      const PartyInput(type: 'supplier', name: '50% Traders', stateCode: '32'),
    );
    final PartyRow plainSupplier = await partyService.create(
      const PartyInput(type: 'supplier', name: '500 Traders', stateCode: '32'),
    );
    final PurchaseService service = makePurchaseService();

    final PurchaseInvoiceRow older = await service.create(
      PurchaseDraft(
        date: DateTime(2026, 12, 10),
        supplierId: pctSupplier.id,
        supplierInvoiceNo: 'BILL-OLD',
        lines: <PurchaseLineInput>[
          PurchaseLineInput(itemId: itemA.id, qtyMilli: 1000, rate: 5000),
        ],
        updateItemPrices: false,
      ),
    );
    final PurchaseInvoiceRow middle = await service.create(
      PurchaseDraft(
        date: DateTime(2026, 12, 15),
        supplierId: tnSupplier.id,
        supplierInvoiceNo: 'TN-99/ABC',
        lines: <PurchaseLineInput>[
          PurchaseLineInput(itemId: itemB.id, qtyMilli: 1000, rate: 20000),
        ],
        updateItemPrices: false,
      ),
    );
    final PurchaseInvoiceRow newest = await service.create(
      PurchaseDraft(
        date: DateTime(2026, 12, 17),
        supplierId: plainSupplier.id,
        supplierInvoiceNo: 'BILL-NEW',
        lines: <PurchaseLineInput>[
          PurchaseLineInput(itemId: itemC.id, qtyMilli: 1000, rate: 500),
        ],
        updateItemPrices: false,
      ),
    );
    await service.cancel(middle.id, 'Duplicate bill');

    final PurchaseDetail detail = await service.get(older.id);
    expect(detail.purchase.entryNo, 'PUR/2026-27/0001');
    expect(detail.supplier.name, '50% Traders');
    expect(detail.lines, hasLength(1));

    await expectLater(
      service.get(99999),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errInvoiceNotFound',
        ),
      ),
    );

    final List<PurchaseListRow> all = await service.list();
    expect(all.map((PurchaseListRow r) => r.purchase.id).toList(), <int>[
      newest.id,
      middle.id,
      older.id,
    ]);

    expect(
      (await service.list(
        from: '2026-12-15',
        to: '2026-12-15',
      )).map((PurchaseListRow r) => r.purchase.id),
      <int>[middle.id],
    );
    expect(
      (await service.list(status: 'cancelled'))
          .map((PurchaseListRow r) => r.purchase.id),
      <int>[middle.id],
    );
    // Search by supplier invoice no, entry no, supplier name, and literal '50%'.
    expect(
      (await service.list(search: 'tn-99/abc'))
          .map((PurchaseListRow r) => r.purchase.id),
      <int>[middle.id],
    );
    expect(
      (await service.list(search: '0003'))
          .map((PurchaseListRow r) => r.purchase.id),
      <int>[newest.id],
    );
    expect(
      (await service.list(search: '50%'))
          .map((PurchaseListRow r) => r.purchase.id),
      <int>[older.id],
    );
  });

  test(
    'permissions for every role on every public PurchaseService method',
    () async {
      await seedFixtures();
      final PurchaseService service = makePurchaseService();

      PurchaseDraft draft({int qtyMilli = 1000}) => PurchaseDraft(
        date: currentClock,
        supplierId: keralaSupplies.id,
        supplierInvoiceNo: 'PERM-1',
        lines: <PurchaseLineInput>[
          PurchaseLineInput(itemId: itemA.id, qtyMilli: qtyMilli, rate: 5000),
        ],
        updateItemPrices: false,
      );

      // Owner and Admin can call every public method.
      for (final AppUser actor in <AppUser>[ownerUser, adminUser]) {
        Session.current = actor;
        await service.preview(draft());
        final PurchaseInvoiceRow p = await service.create(draft());
        await service.get(p.id);
        await service.list();
        await service.supplierInvoiceExists(keralaSupplies.id, 'PERM-1');
        await service.update(p.id, draft(qtyMilli: 2000));
        await service.cancel(p.id, 'Admin/Owner void');
      }

      // User with purchase_by_user == 0 denied everywhere.
      Session.current = staffUser;
      for (final Future<Object?> Function() call
          in <Future<Object?> Function()>[
            () => service.preview(draft()),
            () => service.create(draft()),
            () => service.update(1, draft()),
            () => service.cancel(1, 'Staff void'),
            () => service.get(1),
            () => service.list(),
            () => service.supplierInvoiceExists(keralaSupplies.id, 'PERM-1'),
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

      // User with purchase_by_user == 1 can preview, create, and check supplierInvoiceExists; get/list/update/cancel stay denied.
      Session.current = adminUser;
      await settingsService.set('purchase_by_user', '1');
      Session.current = staffUser;
      await service.preview(draft());
      final PurchaseInvoiceRow userPur = await service.create(draft());
      expect(
        await service.supplierInvoiceExists(keralaSupplies.id, 'PERM-1'),
        isTrue,
      );
      for (final Future<Object?> Function() denied
          in <Future<Object?> Function()>[
            () => service.update(userPur.id, draft(qtyMilli: 2000)),
            () => service.cancel(userPur.id, 'Staff void'),
            () => service.get(userPur.id),
            () => service.list(),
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
