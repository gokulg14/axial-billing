import 'dart:convert';

import '../core/errors/app_exception.dart';
import '../core/utils/dates.dart';
import '../data/database.dart';
import '../data/repositories/item_repository.dart';
import '../data/repositories/purchase_repository.dart';
import 'audit_service.dart';
import 'purchase_create_helper.dart';
import 'purchase_preparation.dart';
import 'purchase_validation.dart';
import 'stock_service.dart';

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
  for (final PurchaseInvoiceItemRow line in lines) {
    qtyByItem[line.itemId] = (qtyByItem[line.itemId] ?? 0) + line.qtyMilli;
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

/// Inserts a new active purchase header from [prepared].
Future<PurchaseInvoiceRow> insertPreparedPurchaseHeader({
  required PurchaseRepository purchaseRepo,
  required String entryNo,
  required String dateIso,
  required PreparedPurchase prepared,
  required int createdBy,
  required String createdAt,
}) {
  return purchaseRepo.insertPurchase(
    PurchaseInvoicesCompanion.insert(
      entryNo: entryNo,
      supplierId: prepared.supplier.id,
      supplierInvoiceNo: prepared.supplierInvoiceNo,
      invoiceDate: dateIso,
      status: 'active',
      subtotal: prepared.totals.subtotal,
      discountTotal: prepared.totals.discountTotal,
      taxableTotal: prepared.totals.taxableTotal,
      cgstTotal: prepared.totals.cgst,
      sgstTotal: prepared.totals.sgst,
      igstTotal: prepared.totals.igst,
      roundOff: prepared.totals.roundOff,
      grandTotal: prepared.totals.grandTotal,
      notes: prepared.notes,
      createdBy: createdBy,
      createdAt: createdAt,
    ),
  );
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

/// Executes stock reversal, cancellation mark, and audit log for [existing].
Future<void> executePurchaseCancel({
  required PurchaseRepository purchaseRepo,
  required StockService stockService,
  required AuditService audit,
  required PurchaseInvoiceRow existing,
  required List<PurchaseInvoiceItemRow> lines,
  required int cancelledBy,
  required DateTime now,
  required String trimmedReason,
  required String updatedNotes,
  required bool allowNegative,
}) async {
  await reversePurchaseStock(
    stockService: stockService,
    purchaseId: existing.id,
    lines: lines,
    dateIso: isoDate(dateOnly(now)),
    note: 'Cancelled ${existing.entryNo}',
    allowNegative: allowNegative,
  );
  await purchaseRepo.markCancelled(
    existing.id,
    cancelledBy: cancelledBy,
    cancelledAt: isoTimestamp(now),
    notes: updatedNotes,
  );
  await audit.log(
    'purchase_cancelled',
    'purchase_invoices',
    existing.id,
    oldJson: jsonEncode(<String, Object?>{
      'status': existing.status,
      'entry_no': existing.entryNo,
    }),
    newJson: jsonEncode(<String, Object?>{
      'status': 'cancelled',
      'entry_no': existing.entryNo,
      'reason': trimmedReason,
    }),
  );
}

/// Executes reversal, line replacement, final stock check, header update, and audit for an edit.
Future<PurchaseInvoiceRow> executePurchaseUpdate({
  required PurchaseRepository purchaseRepo,
  required StockService stockService,
  required ItemRepository itemRepo,
  required AuditService audit,
  required PurchaseInvoiceRow existing,
  required List<PurchaseInvoiceItemRow> oldLines,
  required PreparedPurchase prepared,
  required Set<int> touchedItemIds,
  required String todayIso,
  required String draftDateIso,
  required bool allowNegativeStock,
}) async {
  await reversePurchaseStock(
    stockService: stockService,
    purchaseId: existing.id,
    lines: oldLines,
    dateIso: todayIso,
    note: 'Edit ${existing.entryNo}',
    allowNegative: true,
  );
  await purchaseRepo.deleteLinesByPurchaseId(existing.id);
  final List<PurchaseInvoiceItemRow> newLines =
      await insertPurchaseLinesAndApplyStock(
        purchaseRepo: purchaseRepo,
        stockService: stockService,
        purchaseId: existing.id,
        entryNo: existing.entryNo,
        dateIso: draftDateIso,
        lines: prepared.lines,
        allowNegative: true,
      );
  await verifyPurchaseEditFinalStock(
    itemRepo: itemRepo,
    touchedItemIds: touchedItemIds,
    allowNegativeStock: allowNegativeStock,
  );
  final PurchaseInvoiceRow nextHeader = await updatePreparedPurchaseHeader(
    purchaseRepo: purchaseRepo,
    purchaseId: existing.id,
    dateIso: draftDateIso,
    prepared: prepared,
  );
  await audit.log(
    'purchase_updated',
    'purchase_invoices',
    existing.id,
    oldJson: jsonEncode(purchaseAuditMap(existing, oldLines)),
    newJson: jsonEncode(purchaseAuditMap(nextHeader, newLines)),
  );
  return nextHeader;
}
