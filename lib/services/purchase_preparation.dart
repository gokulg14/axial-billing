import 'dart:convert';

import '../core/errors/app_exception.dart';
import '../core/session/app_user.dart';
import '../core/utils/dates.dart';
import '../data/database.dart';
import '../data/repositories/item_repository.dart';
import '../data/repositories/party_repository.dart';
import '../data/repositories/purchase_repository.dart';
import '../data/repositories/tax_rate_repository.dart';
import 'audit_service.dart';
import 'company_service.dart';
import 'number_series_service.dart';
import 'purchase_models.dart';
import 'purchase_stock_helpers.dart';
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
