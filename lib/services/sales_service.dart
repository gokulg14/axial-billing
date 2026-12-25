import 'dart:convert';

import '../core/errors/app_exception.dart';
import '../core/logging/app_logger.dart';
import '../core/session/app_user.dart';
import '../core/session/permission.dart';
import '../core/session/session.dart';
import '../core/utils/dates.dart';
import '../data/database.dart';
import '../data/repositories/item_repository.dart';
import '../data/repositories/party_repository.dart';
import '../data/repositories/sales_repository.dart';
import '../data/repositories/tax_rate_repository.dart';
import 'audit_service.dart';
import 'company_service.dart';
import 'number_series_service.dart';
import 'sales_models.dart';
import 'sales_preparation.dart';
import 'sales_validation.dart';
import 'settings_service.dart';
import 'stock_service.dart';
import 'tax_service.dart';

export 'sales_models.dart';
export 'sales_providers.dart';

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

  /// Validates [draft] and calculates GST totals without writing. Any logged-in user.
  Future<SalesPreview> preview(SalesDraft draft) async {
    final AppUser actor = Session.requireUser();
    final PreparedSale prepared = await _prepare(draft, actor: actor);
    return SalesPreview(
      lines: prepared.lines.map((PreparedSaleLine l) => l.result).toList(),
      totals: prepared.totals,
    );
  }

  /// Creates a new active sales invoice, allocates a number, and deducts stock. Needs [Permission.createSale].
  Future<SalesInvoiceRow> create(
    SalesDraft draft, {
    bool confirmClockWarning = false,
  }) async {
    Session.requirePermission(Permission.createSale);
    final AppUser actor = Session.requireUser();
    final PreparedSale prepared = await _prepare(draft, actor: actor);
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
      final SalesInvoiceRow invoice = await insertPreparedInvoiceHeader(
        salesRepo: _sales,
        invoiceNo: invoiceNo,
        dateIso: dateIso,
        prepared: prepared,
        createdBy: actor.id,
        createdAt: isoTimestamp(_clock()),
      );
      final List<SalesInvoiceItemRow> inserted =
          await insertSaleLinesAndApplyStock(
            salesRepo: _sales,
            stockService: _stock,
            invoiceId: invoice.id,
            invoiceNo: invoiceNo,
            dateIso: dateIso,
            lines: prepared.lines,
            allowNegative: allowNegative,
          );
      await _audit.log(
        'sale_created',
        'sales_invoices',
        invoice.id,
        newJson: jsonEncode(saleAuditMap(invoice, inserted)),
      );
      return invoice;
    });

    AppLogger.info(
      'sales',
      'Invoice created id=${created.id} lines=${prepared.lines.length}',
    );
    return created;
  }

  /// Edits an active sales invoice in place, reversing old stock and applying new lines. Needs [Permission.editCancelSale].
  Future<SalesInvoiceRow> update(
    int invoiceId,
    SalesDraft draft, {
    bool confirmClockWarning = false,
  }) async {
    Session.requirePermission(Permission.editCancelSale);
    final AppUser actor = Session.requireUser();
    final SalesInvoiceRow existing = await requireActiveSalesInvoice(
      _sales,
      invoiceId,
    );
    final List<SalesInvoiceItemRow> oldLines = await _sales.findLines(
      invoiceId,
    );
    final PreparedSale prepared = await _prepare(draft, actor: actor);
    validateSameFinancialYear(existing.invoiceDate, prepared.draftDate);
    checkSalesClockGuard(
      latestActiveDateIso: await _sales.latestActiveDate(),
      today: _clock(),
      actor: actor,
      confirmClockWarning: confirmClockWarning,
    );
    final bool allowNegative = await _settings.getBool('allow_negative_stock');
    final String dateIso = isoDate(prepared.draftDate);
    final String reverseDateIso = isoDate(dateOnly(_clock()));

    final SalesInvoiceRow updated = await _db.transaction(() async {
      await reverseSaleStock(
        stockService: _stock,
        invoiceId: invoiceId,
        lines: oldLines,
        dateIso: reverseDateIso,
        note: 'Edit ${existing.invoiceNo}',
      );
      await _sales.deleteLinesByInvoiceId(invoiceId);
      final List<SalesInvoiceItemRow> newLines =
          await insertSaleLinesAndApplyStock(
            salesRepo: _sales,
            stockService: _stock,
            invoiceId: invoiceId,
            invoiceNo: existing.invoiceNo,
            dateIso: dateIso,
            lines: prepared.lines,
            allowNegative: allowNegative,
          );
      final SalesInvoiceRow nextHeader = await updatePreparedInvoiceHeader(
        salesRepo: _sales,
        invoiceId: invoiceId,
        dateIso: dateIso,
        prepared: prepared,
      );
      await _audit.log(
        'sale_updated',
        'sales_invoices',
        invoiceId,
        oldJson: jsonEncode(saleAuditMap(existing, oldLines)),
        newJson: jsonEncode(saleAuditMap(nextHeader, newLines)),
      );
      return nextHeader;
    });

    AppLogger.info('sales', 'Invoice updated id=$invoiceId');
    return updated;
  }

  /// Cancels an active sales invoice, restores stock, and records [reason]. Needs [Permission.editCancelSale].
  Future<void> cancel(int invoiceId, String reason) async {
    Session.requirePermission(Permission.editCancelSale);
    final AppUser actor = Session.requireUser();
    final String trimmedReason = validateCancelReason(reason);
    final SalesInvoiceRow existing = await requireActiveSalesInvoice(
      _sales,
      invoiceId,
    );
    final List<SalesInvoiceItemRow> lines = await _sales.findLines(invoiceId);
    final String updatedNotes = appendCancellationReason(
      existing.notes,
      trimmedReason,
    );
    final DateTime now = _clock();

    await _db.transaction(() async {
      await reverseSaleStock(
        stockService: _stock,
        invoiceId: invoiceId,
        lines: lines,
        dateIso: isoDate(dateOnly(now)),
        note: 'Cancelled ${existing.invoiceNo}',
      );
      await _sales.markCancelled(
        invoiceId,
        cancelledBy: actor.id,
        cancelledAt: isoTimestamp(now),
        notes: updatedNotes,
      );
      await _audit.log(
        'sale_cancelled',
        'sales_invoices',
        invoiceId,
        oldJson: jsonEncode(<String, Object?>{
          'status': existing.status,
          'invoice_no': existing.invoiceNo,
        }),
        newJson: jsonEncode(<String, Object?>{
          'status': 'cancelled',
          'invoice_no': existing.invoiceNo,
          'reason': trimmedReason,
        }),
      );
    });
    AppLogger.info('sales', 'Invoice cancelled id=$invoiceId');
  }

  /// Loads a sales invoice header, line snapshots, and party details. Needs [Permission.viewSalesRegister].
  Future<InvoiceDetail> get(int invoiceId) async {
    Session.requirePermission(Permission.viewSalesRegister);
    final SalesInvoiceRow? invoice = await _sales.findById(invoiceId);
    if (invoice == null) {
      throw const AppException('Invoice not found.', key: 'errInvoiceNotFound');
    }
    final List<SalesInvoiceItemRow> lines = await _sales.findLines(invoiceId);
    final PartyRow? party = await _parties.findById(invoice.partyId);
    if (party == null) {
      throw const AppException('Party not found.', key: 'errPartyNotFound');
    }
    return InvoiceDetail(invoice: invoice, lines: lines, party: party);
  }

  /// Searches and lists sales invoices ordered newest first. Needs [Permission.viewSalesRegister].
  Future<List<InvoiceListRow>> list({
    String? from,
    String? to,
    String? search,
    String? status,
    int limit = 200,
  }) async {
    Session.requirePermission(Permission.viewSalesRegister);
    final String? trimmedStatus = status?.trim();
    if (trimmedStatus != null &&
        trimmedStatus.isNotEmpty &&
        trimmedStatus != 'active' &&
        trimmedStatus != 'cancelled') {
      throw const AppException(
        'Invalid invoice status filter.',
        key: 'errInvalidSettingValue',
      );
    }
    return _sales.listInvoices(
      from: from,
      to: to,
      search: search,
      status: trimmedStatus,
      limit: limit <= 0 ? 200 : limit,
    );
  }

  Future<PreparedSale> _prepare(SalesDraft draft, {required AppUser actor}) =>
      prepareSalesDraft(
        draft,
        actor: actor,
        today: _clock(),
        companyService: _company,
        settingsService: _settings,
        parties: _parties,
        items: _items,
        taxRates: _taxRates,
        tax: _tax,
      );
}
