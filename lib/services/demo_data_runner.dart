import 'dart:math';

import '../core/session/app_user.dart';
import '../data/database.dart';
import '../data/repositories/company_repository.dart';
import '../data/repositories/item_repository.dart';
import '../data/repositories/number_series_repository.dart';
import '../data/repositories/party_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../data/repositories/stock_repository.dart';
import '../data/repositories/tax_rate_repository.dart';
import 'audit_service.dart';
import 'company_service.dart';
import 'demo_catalog.dart';
import 'item_service.dart';
import 'number_series_service.dart';
import 'party_service.dart';
import 'purchase_service.dart';
import 'sales_service.dart';
import 'settings_service.dart';
import 'stock_service.dart';
import 'tax_service.dart';

/// Audit wrapper prefixing all actions created during demo population with `demo_`.
class DemoAuditService extends AuditService {
  DemoAuditService(super.db, {super.currentUserId});

  @override
  Future<void> log(
    String action,
    String entity,
    int? entityId, {
    String? oldJson,
    String? newJson,
  }) {
    final String prefixed = action.startsWith('demo_')
        ? action
        : 'demo_$action';
    return super.log(
      prefixed,
      entity,
      entityId,
      oldJson: oldJson,
      newJson: newJson,
    );
  }
}

/// Summary counts produced by demo dataset generation.
class DemoSeedStats {
  const DemoSeedStats({
    required this.itemsCreated,
    required this.customersCreated,
    required this.suppliersCreated,
    required this.purchasesCreated,
    required this.salesCreated,
  });

  final int itemsCreated;
  final int customersCreated;
  final int suppliersCreated;
  final int purchasesCreated;
  final int salesCreated;
}

/// Runs deterministic demo creation across real [ItemService], [PartyService], [PurchaseService], and [SalesService].
Future<DemoSeedStats> runDemoSeed({
  required AppDatabase db,
  required CompanyService companyService,
  required SettingsService settingsService,
  required AppUser actor,
  required String homeState,
  required DateTime baseNow,
}) async {
  DateTime activeDate = DateTime(baseNow.year, baseNow.month, baseNow.day);
  final AuditService demoAudit = DemoAuditService(
    db,
    currentUserId: () => actor.id,
  );
  final StockService stockSvc = StockService(
    db,
    ItemRepository(db),
    StockRepository(db),
    demoAudit,
    clock: () => activeDate,
  );
  final ItemService itemSvc = ItemService(
    db,
    ItemRepository(db),
    TaxRateRepository(db),
    stockSvc,
    demoAudit,
    clock: () => activeDate,
  );
  final PartyService partySvc = PartyService(
    db,
    PartyRepository(db),
    CompanyRepository(db),
    demoAudit,
  );
  final NumberSeriesService numbers = NumberSeriesService(
    db,
    NumberSeriesRepository(db),
    SettingsRepository(db),
  );
  final PurchaseService purchaseSvc = PurchaseService(
    db,
    stockSvc,
    numbers,
    demoAudit,
    const TaxService(),
    settingsService,
    companyService,
    clock: () => activeDate,
  );
  final SalesService salesSvc = SalesService(
    db,
    stockSvc,
    numbers,
    demoAudit,
    const TaxService(),
    settingsService,
    companyService,
    clock: () => activeDate,
  );

  final List<TaxRateRow> activeRates = await TaxRateRepository(db)
      .list(activeOnly: true);
  final Map<int, int> rateByPct = <int, int>{
    for (final TaxRateRow r in activeRates) r.percentX100: r.id,
  };
  final int fallbackRateId = activeRates.first.id;
  final Random rng = Random(42);

  // 1. Seed 40 items across 3 groups with opening stock 20..200.
  activeDate = baseNow.subtract(const Duration(days: 28));
  final List<ItemRow> createdItems = <ItemRow>[];
  final Map<int, int> liveStockMilli = <int, int>{};
  for (final DemoItemSpec spec in kDemoItems) {
    final int qtyUnits = 20 + rng.nextInt(181);
    final int openingMilli = qtyUnits * 1000;
    final int rateId = rateByPct[spec.taxPercentX100] ?? fallbackRateId;
    final ItemRow item = await itemSvc.create(
      spec.toInput(taxRateId: rateId, openingStockMilli: openingMilli),
    );
    createdItems.add(item);
    liveStockMilli[item.id] = openingMilli;
  }

  // 2. Seed 10 customers & 5 suppliers.
  final List<PartyRow> customers = <PartyRow>[];
  for (final PartyInput input in buildDemoCustomers(homeState)) {
    customers.add(await partySvc.create(input));
  }
  final List<PartyRow> suppliers = <PartyRow>[];
  for (final PartyInput input in buildDemoSuppliers(homeState)) {
    suppliers.add(await partySvc.create(input));
  }

  // 3. Seed 4 purchases over days -28 to -20.
  const List<int> purchaseOffsets = <int>[28, 25, 22, 20];
  int purchaseCount = 0;
  for (int i = 0; i < purchaseOffsets.length; i++) {
    activeDate = demoDayAt(baseNow, purchaseOffsets[i]);
    final PartyRow supplier = suppliers[i % suppliers.length];
    final List<PurchaseLineInput> lines = <PurchaseLineInput>[];
    for (int j = 0; j < 2; j++) {
      final ItemRow item = createdItems[(i * 4 + j) % createdItems.length];
      final int qtyMilli = (5 + rng.nextInt(10)) * 1000;
      lines.add(
        PurchaseLineInput(
          itemId: item.id,
          qtyMilli: qtyMilli,
          rate: item.purchasePrice,
        ),
      );
      liveStockMilli[item.id] = (liveStockMilli[item.id] ?? 0) + qtyMilli;
    }
    await purchaseSvc.create(
      PurchaseDraft(
        supplierId: supplier.id,
        supplierInvoiceNo: 'SUP-${20261 + i}',
        date: activeDate,
        lines: lines,
      ),
    );
    purchaseCount++;
  }

  // 4. Seed 30 sales in chronological date order over the last 28 days, cancel 2, edit 1 on today.
  final List<int> offsets = <int>[
    for (int i = 0; i < 30; i++) (27 - ((i * 27) ~/ 29)),
  ];
  const List<String> paymentModes = <String>['cash', 'upi', 'card', 'credit'];
  final List<SalesInvoiceRow> sales = <SalesInvoiceRow>[];

  for (int i = 0; i < offsets.length; i++) {
    activeDate = demoDayAt(baseNow, offsets[i]);
    final int lineCount = 1 + rng.nextInt(5);
    final List<SalesLineInput> lines = <SalesLineInput>[];
    final Set<int> usedIds = <int>{};
    for (int l = 0; l < lineCount; l++) {
      final ItemRow candidate = pickAvailableDemoItem(
        createdItems,
        liveStockMilli,
        usedIds,
        rng,
      );
      usedIds.add(candidate.id);
      final int maxUnits = (liveStockMilli[candidate.id] ?? 0) ~/ 1000;
      final int qtyUnits = min(maxUnits, 1 + rng.nextInt(3));
      if (qtyUnits <= 0) continue;
      final int qtyMilli = qtyUnits * 1000;
      lines.add(
        SalesLineInput(
          itemId: candidate.id,
          qtyMilli: qtyMilli,
          rate: candidate.sellingPrice,
        ),
      );
      liveStockMilli[candidate.id] =
          (liveStockMilli[candidate.id] ?? 0) - qtyMilli;
    }
    final PartyRow customer = customers[i % customers.length];
    final SalesInvoiceRow created = await salesSvc.create(
      SalesDraft(
        partyId: customer.id,
        date: activeDate,
        paymentMode: paymentModes[i % paymentModes.length],
        lines: lines,
      ),
    );
    sales.add(created);
  }

  for (final int cancelIdx in <int>[3, 12]) {
    await salesSvc.cancel(sales[cancelIdx].id, 'Customer changed order');
  }

  final SalesInvoiceRow toEdit = sales.last;
  final InvoiceDetail detail = await salesSvc.get(toEdit.id);
  if (detail.lines.isNotEmpty) {
    final SalesInvoiceItemRow firstLine = detail.lines.first;
    await salesSvc.update(
      toEdit.id,
      SalesDraft(
        partyId: detail.invoice.partyId,
        date: activeDate,
        paymentMode: detail.invoice.paymentMode,
        notes: 'Demo quantity adjusted',
        lines: <SalesLineInput>[
          SalesLineInput(
            itemId: firstLine.itemId,
            qtyMilli: firstLine.qtyMilli + 1000,
            rate: firstLine.rate,
            discountValue: 0,
          ),
          for (final SalesInvoiceItemRow extra in detail.lines.skip(1))
            SalesLineInput(
              itemId: extra.itemId,
              qtyMilli: extra.qtyMilli,
              rate: extra.rate,
              discountValue: 0,
            ),
        ],
      ),
    );
  }

  return DemoSeedStats(
    itemsCreated: createdItems.length,
    customersCreated: customers.length,
    suppliersCreated: suppliers.length,
    purchasesCreated: purchaseCount,
    salesCreated: sales.length,
  );
}
