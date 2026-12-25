import 'dart:convert';

import '../core/errors/app_exception.dart';
import '../core/session/app_user.dart';
import '../data/database.dart';
import '../data/repositories/item_repository.dart';
import '../data/repositories/party_repository.dart';
import '../data/repositories/purchase_repository.dart';
import '../data/repositories/tax_rate_repository.dart';
import 'audit_service.dart';
import 'company_service.dart';
import 'purchase_models.dart';
import 'purchase_validation.dart';
import 'settings_service.dart';
import 'stock_service.dart';
import 'tax_models.dart';
import 'tax_service.dart';

/// Validated purchase line paired with current master item and GST breakdown.
class PreparedPurchaseLine {
  const PreparedPurchaseLine({
    required this.input,
    required this.item,
    required this.taxPercentX100,
    required this.result,
  });

  final PurchaseLineInput input;
  final ItemRow item;
  final int taxPercentX100;
  final LineResult result;
}

/// Validated purchase draft paired with resolved supplier, lines, and totals.
class PreparedPurchase {
  const PreparedPurchase({
    required this.draftDate,
    required this.supplier,
    required this.supplierInvoiceNo,
    required this.notes,
    required this.lines,
    required this.totals,
  });

  final DateTime draftDate;
  final PartyRow supplier;
  final String supplierInvoiceNo;
  final String notes;
  final List<PreparedPurchaseLine> lines;
  final InvoiceTotals totals;
}

/// Validates and computes a [PurchaseDraft] against current master records and settings.
Future<PreparedPurchase> preparePurchaseDraft(
  PurchaseDraft draft, {
  required AppUser actor,
  required DateTime today,
  required CompanyService companyService,
  required SettingsService settingsService,
  required PartyRepository parties,
  required ItemRepository items,
  required TaxRateRepository taxRates,
  required TaxService tax,
}) async {
  final CompanyRow? company = await companyService.get();
  if (!CompanyService.isSetupComplete(company)) {
    throw const AppException(
      'Complete the company setup first.',
      key: 'errCompanySetup',
    );
  }

  final DiscountMode discountMode =
      (await settingsService.getString('discount_mode')) == 'amount'
      ? DiscountMode.amount
      : DiscountMode.percent;
  validatePurchaseLineInputs(draft.lines, discountMode);

  final PartyRow? supplier = await parties.findById(draft.supplierId);
  if (supplier == null || supplier.isActive != 1) {
    throw const AppException('Party not found.', key: 'errPartyNotFound');
  }
  if (supplier.type != 'supplier' && supplier.type != 'both') {
    throw const AppException(
      'Selected party is not a supplier.',
      key: 'errPartyNotSupplier',
    );
  }

  final String supplierInvoiceNo = validateSupplierInvoiceNo(
    draft.supplierInvoiceNo,
  );

  final List<ItemRow> resolvedItems = <ItemRow>[];
  final List<int> taxPercents = <int>[];
  for (final PurchaseLineInput line in draft.lines) {
    final ItemRow? item = await items.findById(line.itemId);
    if (item == null || item.isActive != 1) {
      throw const AppException('Item not found.', key: 'errItemNotFound');
    }
    final TaxRateRow? taxRate = await taxRates.findById(item.taxRateId);
    if (taxRate == null) {
      throw const AppException(
        'Tax rate not found.',
        key: 'errInvalidSettingValue',
      );
    }
    resolvedItems.add(item);
    taxPercents.add(taxRate.percentX100);
  }

  final String notes = validateDocumentNotes(draft.notes);
  final DateTime draftDate = validateDocumentDate(
    draftDate: draft.date,
    today: today,
    role: actor.role,
  );

  final bool pricesIncludeTax = await settingsService.getBool(
    'prices_include_tax',
  );
  final bool roundOff = await settingsService.getBool('round_off');
  final bool sameState = tax.isSameState(
    company!.stateCode,
    supplier.stateCode,
  );

  final List<PreparedPurchaseLine> preparedLines = <PreparedPurchaseLine>[];
  for (int i = 0; i < draft.lines.length; i++) {
    final PurchaseLineInput input = draft.lines[i];
    final LineResult result = tax.calcLine(
      LineInput(
        qtyMilli: input.qtyMilli,
        rate: input.rate,
        discountMode: discountMode,
        discountValue: input.discountValue,
        taxPercentX100: taxPercents[i],
      ),
      pricesIncludeTax: pricesIncludeTax,
      sameState: sameState,
    );
    preparedLines.add(
      PreparedPurchaseLine(
        input: input,
        item: resolvedItems[i],
        taxPercentX100: taxPercents[i],
        result: result,
      ),
    );
  }

  final InvoiceTotals totals = tax.calcInvoice(
    preparedLines.map((PreparedPurchaseLine l) => l.result).toList(),
    roundOff: roundOff,
  );

  return PreparedPurchase(
    draftDate: draftDate,
    supplier: supplier,
    supplierInvoiceNo: supplierInvoiceNo,
    notes: notes,
    lines: preparedLines,
    totals: totals,
  );
}

/// Inserts purchase lines and applies `purchase` inbound stock movements.
Future<List<PurchaseInvoiceItemRow>> insertPurchaseLinesAndApplyStock({
  required PurchaseRepository purchaseRepo,
  required StockService stockService,
  required int purchaseId,
  required String entryNo,
  required String dateIso,
  required List<PreparedPurchaseLine> lines,
  bool allowNegative = false,
}) async {
  final List<PurchaseInvoiceItemRow> inserted = <PurchaseInvoiceItemRow>[];
  for (final PreparedPurchaseLine line in lines) {
    inserted.add(
      await purchaseRepo.insertLine(
        PurchaseInvoiceItemsCompanion.insert(
          purchaseId: purchaseId,
          itemId: line.item.id,
          itemName: line.item.name,
          hsn: line.item.hsn,
          unit: line.item.unit,
          qtyMilli: line.input.qtyMilli,
          rate: line.input.rate,
          discount: line.result.discount,
          taxPercentX100: line.taxPercentX100,
          taxable: line.result.taxable,
          cgst: line.result.cgst,
          sgst: line.result.sgst,
          igst: line.result.igst,
          lineTotal: line.result.total,
        ),
      ),
    );
    await stockService.applyMovement(
      itemId: line.item.id,
      date: dateIso,
      qtyInMilli: line.input.qtyMilli,
      refType: 'purchase',
      refId: purchaseId,
      note: entryNo,
      allowNegative: allowNegative,
    );
  }
  return inserted;
}

/// Updates `items.purchase_price` from the LAST line of each item when different
/// from its stored cost price, writing one `item_cost_updated` audit entry each.
Future<void> applyUpdatedItemCosts({
  required ItemRepository itemRepo,
  required AuditService audit,
  required List<PreparedPurchaseLine> lines,
}) async {
  final Map<int, int> targetCostByItem = <int, int>{};
  final Map<int, int> initialCostByItem = <int, int>{};
  for (final PreparedPurchaseLine line in lines) {
    initialCostByItem.putIfAbsent(line.item.id, () => line.item.purchasePrice);
    targetCostByItem[line.item.id] = computeNetUnitCostPaise(
      line.result.taxable,
      line.input.qtyMilli,
    );
  }
  for (final MapEntry<int, int> entry in targetCostByItem.entries) {
    final int itemId = entry.key;
    final int newCost = entry.value;
    final int oldCost = initialCostByItem[itemId]!;
    if (newCost == oldCost) {
      continue;
    }
    await itemRepo.setPurchasePrice(itemId, newCost);
    await audit.log(
      'item_cost_updated',
      'items',
      itemId,
      oldJson: jsonEncode(<String, Object?>{'purchase_price': oldCost}),
      newJson: jsonEncode(<String, Object?>{'purchase_price': newCost}),
    );
  }
}

/// Fetches an active purchase row or throws `errInvoiceNotFound` / `errInvoiceCancelled`.
Future<PurchaseInvoiceRow> requireActivePurchase(
  PurchaseRepository repo,
  int purchaseId,
) async {
  final PurchaseInvoiceRow? purchase = await repo.findById(purchaseId);
  if (purchase == null) {
    throw const AppException('Invoice not found.', key: 'errInvoiceNotFound');
  }
  if (purchase.status != 'active') {
    throw const AppException(
      'This document is already cancelled.',
      key: 'errInvoiceCancelled',
    );
  }
  return purchase;
}

/// Verifies every item in [lines] (summed per item) has enough stock to reverse
/// when cancelling a purchase, throwing `errCancelStockSold` if short.
Future<void> verifyPurchaseCancelStock({
  required ItemRepository itemRepo,
  required List<PurchaseInvoiceItemRow> lines,
  required bool allowNegativeStock,
}) async {
  if (allowNegativeStock) {
    return;
  }
  final Map<int, int> qtyByItem = <int, int>{};
  final Map<int, String> nameByItem = <int, String>{};
  for (final PurchaseInvoiceItemRow line in lines) {
    qtyByItem[line.itemId] = (qtyByItem[line.itemId] ?? 0) + line.qtyMilli;
    nameByItem[line.itemId] = line.itemName;
  }
  for (final MapEntry<int, int> entry in qtyByItem.entries) {
    final ItemRow? item = await itemRepo.findById(entry.key);
    if (item == null) {
      throw const AppException('Item not found.', key: 'errItemNotFound');
    }
    if (item.stockQtyMilli < entry.value) {
      throw AppException(
        'Cannot cancel: stock of ${item.name} has already been sold.',
        key: 'errCancelStockSold',
        params: <String, String>{'item': item.name},
      );
    }
  }
}

/// Reverses existing purchase lines out of stock (`qtyOutMilli`, `refType: 'cancel'`).
Future<void> reversePurchaseStock({
  required StockService stockService,
  required int purchaseId,
  required List<PurchaseInvoiceItemRow> lines,
  required String dateIso,
  required String note,
  required bool allowNegative,
}) async {
  for (final PurchaseInvoiceItemRow line in lines) {
    await stockService.applyMovement(
      itemId: line.itemId,
      date: dateIso,
      qtyOutMilli: line.qtyMilli,
      refType: 'cancel',
      refId: purchaseId,
      note: note,
      allowNegative: allowNegative,
    );
  }
}

/// Verifies every item in [touchedItemIds] ends with non-negative stock unless
/// [allowNegativeStock] is enabled, throwing `errEditStockSold` otherwise.
Future<void> verifyPurchaseEditFinalStock({
  required ItemRepository itemRepo,
  required Set<int> touchedItemIds,
  required bool allowNegativeStock,
}) async {
  if (allowNegativeStock) {
    return;
  }
  for (final int itemId in touchedItemIds) {
    final ItemRow? item = await itemRepo.findById(itemId);
    if (item != null && item.stockQtyMilli < 0) {
      throw AppException(
        'Cannot save: stock of ${item.name} would go below zero.',
        key: 'errEditStockSold',
        params: <String, String>{'item': item.name},
      );
    }
  }
}

/// Updates an existing purchase invoice header from [prepared].
Future<PurchaseInvoiceRow> updatePreparedPurchaseHeader({
  required PurchaseRepository purchaseRepo,
  required int purchaseId,
  required String dateIso,
  required PreparedPurchase prepared,
}) {
  return purchaseRepo.updatePurchase(
    purchaseId,
    supplierId: prepared.supplier.id,
    supplierInvoiceNo: prepared.supplierInvoiceNo,
    invoiceDate: dateIso,
    subtotal: prepared.totals.subtotal,
    discountTotal: prepared.totals.discountTotal,
    taxableTotal: prepared.totals.taxableTotal,
    cgstTotal: prepared.totals.cgst,
    sgstTotal: prepared.totals.sgst,
    igstTotal: prepared.totals.igst,
    roundOff: prepared.totals.roundOff,
    grandTotal: prepared.totals.grandTotal,
    notes: prepared.notes,
  );
}
