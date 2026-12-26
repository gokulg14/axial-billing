import '../core/errors/app_exception.dart';
import '../core/session/app_user.dart';
import '../data/database.dart';
import '../data/repositories/item_repository.dart';
import '../data/repositories/party_repository.dart';
import '../data/repositories/tax_rate_repository.dart';
import 'company_service.dart';
import 'purchase_models.dart';
import 'purchase_validation.dart';
import 'settings_service.dart';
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

/// Validates and computes a [PurchaseDraft] without requiring supplier or supplier invoice number.
Future<PurchasePreview> preparePurchasePreview(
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
  final CompanyRow company = await _requireCompany(companyService);
  PartyRow? supplier;
  if (draft.supplierId != null) {
    supplier = await _resolveActiveSupplier(parties, draft.supplierId);
  }
  final ({
    DateTime draftDate,
    String notes,
    List<PreparedPurchaseLine> lines,
    InvoiceTotals totals,
  })
  computed = await _computePreparedLines(
    draft,
    actor: actor,
    today: today,
    company: company,
    supplierStateCode: supplier?.stateCode,
    settingsService: settingsService,
    items: items,
    taxRates: taxRates,
    tax: tax,
  );
  return PurchasePreview(
    lines: computed.lines.map((PreparedPurchaseLine l) => l.result).toList(),
    totals: computed.totals,
  );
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
  final CompanyRow company = await _requireCompany(companyService);
  final DiscountMode discountMode =
      (await settingsService.getString('discount_mode')) == 'amount'
      ? DiscountMode.amount
      : DiscountMode.percent;
  validatePurchaseLineInputs(draft.lines, discountMode);
  final PartyRow supplier = await _resolveActiveSupplier(
    parties,
    draft.supplierId,
  );
  final String supplierInvoiceNo = validateSupplierInvoiceNo(
    draft.supplierInvoiceNo,
  );
  final ({
    DateTime draftDate,
    String notes,
    List<PreparedPurchaseLine> lines,
    InvoiceTotals totals,
  })
  computed = await _computePreparedLines(
    draft,
    actor: actor,
    today: today,
    company: company,
    supplierStateCode: supplier.stateCode,
    settingsService: settingsService,
    items: items,
    taxRates: taxRates,
    tax: tax,
  );

  return PreparedPurchase(
    draftDate: computed.draftDate,
    supplier: supplier,
    supplierInvoiceNo: supplierInvoiceNo,
    notes: computed.notes,
    lines: computed.lines,
    totals: computed.totals,
  );
}

Future<CompanyRow> _requireCompany(CompanyService companyService) async {
  final CompanyRow? company = await companyService.get();
  if (!CompanyService.isSetupComplete(company)) {
    throw const AppException(
      'Complete the company setup first.',
      key: 'errCompanySetup',
    );
  }
  return company!;
}

Future<PartyRow> _resolveActiveSupplier(
  PartyRepository parties,
  int? supplierId,
) async {
  final PartyRow? supplier = supplierId == null
      ? null
      : await parties.findById(supplierId);
  if (supplier == null || supplier.isActive != 1) {
    throw const AppException('Party not found.', key: 'errPartyNotFound');
  }
  if (supplier.type != 'supplier' && supplier.type != 'both') {
    throw const AppException(
      'Selected party is not a supplier.',
      key: 'errPartyNotSupplier',
    );
  }
  return supplier;
}

Future<
  ({
    DateTime draftDate,
    String notes,
    List<PreparedPurchaseLine> lines,
    InvoiceTotals totals,
  })
>
_computePreparedLines(
  PurchaseDraft draft, {
  required AppUser actor,
  required DateTime today,
  required CompanyRow company,
  required String? supplierStateCode,
  required SettingsService settingsService,
  required ItemRepository items,
  required TaxRateRepository taxRates,
  required TaxService tax,
}) async {
  final DiscountMode discountMode =
      (await settingsService.getString('discount_mode')) == 'amount'
      ? DiscountMode.amount
      : DiscountMode.percent;
  validatePurchaseLineInputs(draft.lines, discountMode);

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
  final bool sameState = tax.isSameState(company.stateCode, supplierStateCode);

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
  return (
    draftDate: draftDate,
    notes: notes,
    lines: preparedLines,
    totals: totals,
  );
}
