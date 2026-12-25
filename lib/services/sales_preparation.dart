import '../core/errors/app_exception.dart';
import '../core/session/app_user.dart';
import '../data/database.dart';
import '../data/repositories/item_repository.dart';
import '../data/repositories/party_repository.dart';
import '../data/repositories/tax_rate_repository.dart';
import 'company_service.dart';
import 'sales_models.dart';
import 'sales_validation.dart';
import 'settings_service.dart';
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
