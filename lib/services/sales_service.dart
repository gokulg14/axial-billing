import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/errors/app_exception.dart';
import '../core/logging/app_logger.dart';
import '../core/session/app_user.dart';
import '../core/session/permission.dart';
import '../core/session/session.dart';
import '../core/utils/dates.dart';
import '../data/database.dart';
import '../data/providers.dart';
import '../data/repositories/item_repository.dart';
import '../data/repositories/party_repository.dart';
import '../data/repositories/sales_repository.dart';
import '../data/repositories/tax_rate_repository.dart';
import 'audit_service.dart';
import 'company_service.dart';
import 'number_series_service.dart';
import 'sales_models.dart';
import 'sales_validation.dart';
import 'settings_service.dart';
import 'stock_service.dart';
import 'tax_models.dart';
import 'tax_service.dart';

export 'sales_models.dart';

class _PreparedLine {
  const _PreparedLine({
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

class _PreparedSale {
  const _PreparedSale({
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
  final List<_PreparedLine> lines;
  final InvoiceTotals totals;
}

/// Manages sales invoice preview, creation, editing, cancellation, and lookup.
class SalesService {
  SalesService(
    this._db,
    this._stock,
    this._numbers,
    this._audit,
    this._tax,
    this._settings,
    this._company, {
    SalesRepository? salesRepo,
    ItemRepository? itemRepo,
    PartyRepository? partyRepo,
    TaxRateRepository? taxRateRepo,
    DateTime Function()? clock,
  }) : _sales = salesRepo ?? SalesRepository(_db),
       _items = itemRepo ?? ItemRepository(_db),
       _parties = partyRepo ?? PartyRepository(_db),
       _taxRates = taxRateRepo ?? TaxRateRepository(_db),
       _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final StockService _stock;
  final NumberSeriesService _numbers;
  final AuditService _audit;
  final TaxService _tax;
  final SettingsService _settings;
  final CompanyService _company;
  final SalesRepository _sales;
  final ItemRepository _items;
  final PartyRepository _parties;
  final TaxRateRepository _taxRates;
  final DateTime Function() _clock;

  /// Validates [draft] and calculates GST line/invoice totals without writing.
  /// Needs any logged-in user.
  Future<SalesPreview> preview(SalesDraft draft) async {
    final AppUser actor = Session.requireUser();
    final _PreparedSale prepared = await _prepare(draft, actor: actor);
    return SalesPreview(
      lines: prepared.lines.map((_PreparedLine l) => l.result).toList(),
      totals: prepared.totals,
    );
  }

  /// Creates a new active sales invoice, allocates a number, and deducts stock.
  /// Needs [Permission.createSale].
  Future<SalesInvoiceRow> create(
    SalesDraft draft, {
    bool confirmClockWarning = false,
  }) async {
    Session.requirePermission(Permission.createSale);
    final AppUser actor = Session.requireUser();
    final _PreparedSale prepared = await _prepare(draft, actor: actor);
    checkSalesClockGuard(
      latestActiveDateIso: await _sales.latestActiveDate(),
      today: _clock(),
      actor: actor,
      confirmClockWarning: confirmClockWarning,
    );
    final bool allowNegative = await _settings.getBool('allow_negative_stock');
    final String dateIso = isoDate(prepared.draftDate);

    final SalesInvoiceRow created = await _db.transaction(() async {
      final String invoiceNo = await _numbers.next('sales', prepared.draftDate);
      final SalesInvoiceRow invoice = await _sales.insertInvoice(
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
          createdBy: actor.id,
          createdAt: isoTimestamp(_clock()),
        ),
      );

      final List<SalesInvoiceItemRow> insertedLines = <SalesInvoiceItemRow>[];
      for (final _PreparedLine line in prepared.lines) {
        insertedLines.add(
          await _sales.insertLine(
            SalesInvoiceItemsCompanion.insert(
              invoiceId: invoice.id,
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
        await _stock.applyMovement(
          itemId: line.item.id,
          date: dateIso,
          qtyOutMilli: line.input.qtyMilli,
          refType: 'sale',
          refId: invoice.id,
          note: invoiceNo,
          allowNegative: allowNegative,
        );
      }

      await _audit.log(
        'sale_created',
        'sales_invoices',
        invoice.id,
        newJson: jsonEncode(saleAuditMap(invoice, insertedLines)),
      );
      return invoice;
    });

    AppLogger.info(
      'sales',
      'Invoice created id=${created.id} lines=${prepared.lines.length}',
    );
    return created;
  }

  Future<_PreparedSale> _prepare(
    SalesDraft draft, {
    required AppUser actor,
  }) async {
    final CompanyRow? company = await _company.get();
    if (!CompanyService.isSetupComplete(company)) {
      throw const AppException(
        'Complete the company setup first.',
        key: 'errCompanySetup',
      );
    }

    final DiscountMode discountMode =
        (await _settings.getString('discount_mode')) == 'amount'
        ? DiscountMode.amount
        : DiscountMode.percent;
    validateSalesLineInputs(draft.lines, discountMode);

    final PartyRow? party = await _parties.findById(draft.partyId);
    if (party == null || party.isActive != 1) {
      throw const AppException('Party not found.', key: 'errPartyNotFound');
    }
    if (party.type != 'customer' && party.type != 'both') {
      throw const AppException(
        'Selected party is not a customer.',
        key: 'errPartyNotCustomer',
      );
    }

    final List<ItemRow> items = <ItemRow>[];
    final List<int> taxPercents = <int>[];
    for (final SalesLineInput line in draft.lines) {
      final ItemRow? item = await _items.findById(line.itemId);
      if (item == null || item.isActive != 1) {
        throw const AppException('Item not found.', key: 'errItemNotFound');
      }
      final TaxRateRow? taxRate = await _taxRates.findById(item.taxRateId);
      if (taxRate == null) {
        throw const AppException(
          'Tax rate not found.',
          key: 'errInvalidSettingValue',
        );
      }
      items.add(item);
      taxPercents.add(taxRate.percentX100);
    }

    final String paymentMode = validatePaymentMode(draft.paymentMode);
    final String notes = validateSalesNotes(draft.notes);
    final DateTime draftDate = validateSalesDate(
      draftDate: draft.date,
      today: _clock(),
      role: actor.role,
    );

    final bool pricesIncludeTax = await _settings.getBool('prices_include_tax');
    final bool roundOff = await _settings.getBool('round_off');
    final bool sameState = _tax.isSameState(
      company!.stateCode,
      party.stateCode,
    );

    final List<_PreparedLine> preparedLines = <_PreparedLine>[];
    for (int i = 0; i < draft.lines.length; i++) {
      final SalesLineInput input = draft.lines[i];
      final LineResult result = _tax.calcLine(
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
        _PreparedLine(
          input: input,
          item: items[i],
          taxPercentX100: taxPercents[i],
          result: result,
        ),
      );
    }

    final InvoiceTotals totals = _tax.calcInvoice(
      preparedLines.map((_PreparedLine l) => l.result).toList(),
      roundOff: roundOff,
    );

    return _PreparedSale(
      draftDate: draftDate,
      party: party,
      paymentMode: paymentMode,
      notes: notes,
      lines: preparedLines,
      totals: totals,
    );
  }
}

/// Provides the pure-Dart [TaxService].
final Provider<TaxService> taxServiceProvider = Provider<TaxService>(
  (Ref ref) => const TaxService(),
);

/// Provides the application [SalesService].
final Provider<SalesService> salesServiceProvider = Provider<SalesService>(
  (Ref ref) => SalesService(
    ref.watch(appDatabaseProvider),
    ref.watch(stockServiceProvider),
    ref.watch(numberSeriesServiceProvider),
    ref.watch(auditServiceProvider),
    ref.watch(taxServiceProvider),
    ref.watch(settingsServiceProvider),
    ref.watch(companyServiceProvider),
    salesRepo: ref.watch(salesRepositoryProvider),
    itemRepo: ref.watch(itemRepositoryProvider),
    partyRepo: ref.watch(partyRepositoryProvider),
    taxRateRepo: ref.watch(taxRateRepositoryProvider),
  ),
);
