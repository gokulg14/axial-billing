import '../core/errors/app_exception.dart';
import '../core/session/app_user.dart';
import '../data/database.dart';
import '../data/repositories/item_repository.dart';
import '../data/repositories/party_repository.dart';
import '../data/repositories/sales_repository.dart';
import '../data/repositories/tax_rate_repository.dart';
import 'company_service.dart';
import 'sales_models.dart';
import 'sales_validation.dart';
import 'settings_service.dart';
import 'stock_service.dart';
import 'tax_models.dart';
import 'tax_service.dart';

/// Validated sales line paired with current master item and computed tax result.
class PreparedSaleLine {
  const PreparedSaleLine({
    required this.input,
    required this.item,
    required this.taxPercentX100,
    required this.result,
  });

  final SalesLineInput input;
  final ItemRow item;
  final int taxPercentX100;
  final LineResult result;
}

/// Validated sales draft paired with resolved party, lines, and invoice totals.
class PreparedSale {
  const PreparedSale({
    required this.draftDate,
    required this.party,
    required this.paymentMode,
    required this.notes,
    required this.lines,
    required this.totals,
  });

  final DateTime draftDate;
  final PartyRow party;
  final String paymentMode;
  final String notes;
  final List<PreparedSaleLine> lines;
  final InvoiceTotals totals;
}

/// Validates and computes a [SalesDraft] against current master records and settings.
Future<PreparedSale> prepareSalesDraft(
  SalesDraft draft, {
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
  validateSalesLineInputs(draft.lines, discountMode);

  final PartyRow? party = await parties.findById(draft.partyId);
  if (party == null || party.isActive != 1) {
    throw const AppException('Party not found.', key: 'errPartyNotFound');
  }
  if (party.type != 'customer' && party.type != 'both') {
    throw const AppException(
      'Selected party is not a customer.',
      key: 'errPartyNotCustomer',
    );
  }

  final List<ItemRow> resolvedItems = <ItemRow>[];
  final List<int> taxPercents = <int>[];
  for (final SalesLineInput line in draft.lines) {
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

  final String paymentMode = validatePaymentMode(draft.paymentMode);
  final String notes = validateSalesNotes(draft.notes);
  final DateTime draftDate = validateSalesDate(
    draftDate: draft.date,
    today: today,
    role: actor.role,
  );

  final bool pricesIncludeTax = await settingsService.getBool(
    'prices_include_tax',
  );
  final bool roundOff = await settingsService.getBool('round_off');
  final bool sameState = tax.isSameState(company!.stateCode, party.stateCode);

  final List<PreparedSaleLine> preparedLines = <PreparedSaleLine>[];
  for (int i = 0; i < draft.lines.length; i++) {
    final SalesLineInput input = draft.lines[i];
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
      PreparedSaleLine(
        input: input,
        item: resolvedItems[i],
        taxPercentX100: taxPercents[i],
        result: result,
      ),
    );
  }

  final InvoiceTotals totals = tax.calcInvoice(
    preparedLines.map((PreparedSaleLine l) => l.result).toList(),
    roundOff: roundOff,
  );

  return PreparedSale(
    draftDate: draftDate,
    party: party,
    paymentMode: paymentMode,
    notes: notes,
    lines: preparedLines,
    totals: totals,
  );
}

/// Inserts prepared invoice lines and applies `sale` outbound stock movements.
Future<List<SalesInvoiceItemRow>> insertSaleLinesAndApplyStock({
  required SalesRepository salesRepo,
  required StockService stockService,
  required int invoiceId,
  required String invoiceNo,
  required String dateIso,
  required List<PreparedSaleLine> lines,
  required bool allowNegative,
}) async {
  final List<SalesInvoiceItemRow> inserted = <SalesInvoiceItemRow>[];
  for (final PreparedSaleLine line in lines) {
    inserted.add(
      await salesRepo.insertLine(
        SalesInvoiceItemsCompanion.insert(
          invoiceId: invoiceId,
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
          costPrice: line.item.purchasePrice,
        ),
      ),
    );
    await stockService.applyMovement(
      itemId: line.item.id,
      date: dateIso,
      qtyOutMilli: line.input.qtyMilli,
      refType: 'sale',
      refId: invoiceId,
      note: invoiceNo,
      allowNegative: allowNegative,
    );
  }
  return inserted;
}

/// Reverses existing invoice lines back into stock (`refType: 'cancel'`).
Future<void> reverseSaleStock({
  required StockService stockService,
  required int invoiceId,
  required List<SalesInvoiceItemRow> lines,
  required String dateIso,
  required String note,
}) async {
  for (final SalesInvoiceItemRow line in lines) {
    await stockService.applyMovement(
      itemId: line.itemId,
      date: dateIso,
      qtyInMilli: line.qtyMilli,
      refType: 'cancel',
      refId: invoiceId,
      note: note,
      allowNegative: true,
    );
  }
}

/// Fetches an active invoice row or throws `errInvoiceNotFound` / `errInvoiceCancelled`.
Future<SalesInvoiceRow> requireActiveSalesInvoice(
  SalesRepository salesRepo,
  int invoiceId,
) async {
  final SalesInvoiceRow? invoice = await salesRepo.findById(invoiceId);
  if (invoice == null) {
    throw const AppException('Invoice not found.', key: 'errInvoiceNotFound');
  }
  if (invoice.status != 'active') {
    throw const AppException(
      'This document is already cancelled.',
      key: 'errInvoiceCancelled',
    );
  }
  return invoice;
}

/// Inserts a new active sales invoice header from [prepared].
Future<SalesInvoiceRow> insertPreparedInvoiceHeader({
  required SalesRepository salesRepo,
  required String invoiceNo,
  required String dateIso,
  required PreparedSale prepared,
  required int createdBy,
  required String createdAt,
}) {
  return salesRepo.insertInvoice(
    SalesInvoicesCompanion.insert(
      invoiceNo: invoiceNo,
      invoiceDate: dateIso,
      partyId: prepared.party.id,
      status: 'active',
      subtotal: prepared.totals.subtotal,
      discountTotal: prepared.totals.discountTotal,
      taxableTotal: prepared.totals.taxableTotal,
      cgstTotal: prepared.totals.cgst,
      sgstTotal: prepared.totals.sgst,
      igstTotal: prepared.totals.igst,
      roundOff: prepared.totals.roundOff,
      grandTotal: prepared.totals.grandTotal,
      paymentMode: prepared.paymentMode,
      notes: prepared.notes,
      createdBy: createdBy,
      createdAt: createdAt,
    ),
  );
}

/// Updates an existing invoice header from [prepared].
Future<SalesInvoiceRow> updatePreparedInvoiceHeader({
  required SalesRepository salesRepo,
  required int invoiceId,
  required String dateIso,
  required PreparedSale prepared,
}) {
  return salesRepo.updateInvoice(
    invoiceId,
    invoiceDate: dateIso,
    partyId: prepared.party.id,
    subtotal: prepared.totals.subtotal,
    discountTotal: prepared.totals.discountTotal,
    taxableTotal: prepared.totals.taxableTotal,
    cgstTotal: prepared.totals.cgst,
    sgstTotal: prepared.totals.sgst,
    igstTotal: prepared.totals.igst,
    roundOff: prepared.totals.roundOff,
    grandTotal: prepared.totals.grandTotal,
    paymentMode: prepared.paymentMode,
    notes: prepared.notes,
  );
}
