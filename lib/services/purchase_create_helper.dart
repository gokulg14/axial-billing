import 'dart:convert';

import '../core/session/app_user.dart';
import '../core/utils/dates.dart';
import '../data/database.dart';
import '../data/repositories/item_repository.dart';
import '../data/repositories/purchase_repository.dart';
import 'audit_service.dart';
import 'number_series_service.dart';
import 'purchase_preparation.dart';
import 'purchase_stock_helpers.dart';
import 'purchase_validation.dart';
import 'stock_service.dart';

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

/// Executes number allocation, header/line insertion, stock increase, cost update, and audit for create.
Future<PurchaseInvoiceRow> executePurchaseCreate({
  required NumberSeriesService numbers,
  required PurchaseRepository purchaseRepo,
  required StockService stockService,
  required ItemRepository itemRepo,
  required AuditService audit,
  required PreparedPurchase prepared,
  required AppUser actor,
  required DateTime now,
  required bool updateItemPrices,
}) async {
  final String dateIso = isoDate(prepared.draftDate);
  final String entryNo = await numbers.next('purchase', prepared.draftDate);
  final PurchaseInvoiceRow purchase = await insertPreparedPurchaseHeader(
    purchaseRepo: purchaseRepo,
    entryNo: entryNo,
    dateIso: dateIso,
    prepared: prepared,
    createdBy: actor.id,
    createdAt: isoTimestamp(now),
  );
  final List<PurchaseInvoiceItemRow> inserted =
      await insertPurchaseLinesAndApplyStock(
        purchaseRepo: purchaseRepo,
        stockService: stockService,
        purchaseId: purchase.id,
        entryNo: entryNo,
        dateIso: dateIso,
        lines: prepared.lines,
      );
  if (updateItemPrices) {
    await applyUpdatedItemCosts(
      itemRepo: itemRepo,
      audit: audit,
      lines: prepared.lines,
    );
  }
  await audit.log(
    'purchase_created',
    'purchase_invoices',
    purchase.id,
    newJson: jsonEncode(purchaseAuditMap(purchase, inserted)),
  );
  return purchase;
}
