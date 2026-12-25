import 'dart:convert';

import '../core/logging/app_logger.dart';
import '../core/session/app_user.dart';
import '../core/session/permission.dart';
import '../core/session/session.dart';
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
import 'purchase_preparation.dart';
import 'purchase_validation.dart';
import 'settings_service.dart';
import 'stock_service.dart';
import 'tax_service.dart';

export 'purchase_models.dart';
export 'purchase_providers.dart';

/// Manages purchase entry preview, creation, editing, cancellation, and lookup.
class PurchaseService {
  PurchaseService(
    this._db,
    this._stock,
    this._numbers,
    this._audit,
    this._tax,
    this._settings,
    this._company, {
    PurchaseRepository? purchaseRepo,
    ItemRepository? itemRepo,
    PartyRepository? partyRepo,
    TaxRateRepository? taxRateRepo,
    DateTime Function()? clock,
  }) : _purchases = purchaseRepo ?? PurchaseRepository(_db),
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
  final PurchaseRepository _purchases;
  final ItemRepository _items;
  final PartyRepository _parties;
  final TaxRateRepository _taxRates;
  final DateTime Function() _clock;

  /// Validates [draft] and computes GST line and invoice totals without writing.
  /// Needs [Permission.createPurchase] (for User, only when `purchase_by_user` is 1)
  /// or [Permission.viewPurchaseRegister].
  Future<PurchasePreview> preview(PurchaseDraft draft) async {
    final AppUser actor = Session.requireUser();
    if (!actor.role.can(Permission.viewPurchaseRegister)) {
      final bool purchaseByUser = await _settings.getBool('purchase_by_user');
      Session.requirePermission(
        Permission.createPurchase,
        purchaseByUser: purchaseByUser,
      );
    }
    final PreparedPurchase prepared = await _prepare(draft, actor: actor);
    return PurchasePreview(
      lines: prepared.lines.map((PreparedPurchaseLine l) => l.result).toList(),
      totals: prepared.totals,
    );
  }

  /// Creates an active purchase entry, raises stock, and optionally updates item costs.
  /// Needs [Permission.createPurchase] (`purchase_by_user == 1` for User role).
  Future<PurchaseInvoiceRow> create(
    PurchaseDraft draft, {
    bool confirmClockWarning = false,
  }) async {
    final AppUser actor = Session.requireUser();
    final bool purchaseByUser = await _settings.getBool('purchase_by_user');
    Session.requirePermission(
      Permission.createPurchase,
      purchaseByUser: purchaseByUser,
    );

    final PreparedPurchase prepared = await _prepare(draft, actor: actor);
    checkDocumentClockGuard(
      latestActiveDateIso: await _purchases.latestActiveDate(),
      today: _clock(),
      actor: actor,
      confirmClockWarning: confirmClockWarning,
    );

    final String dateIso = isoDate(prepared.draftDate);
    final PurchaseInvoiceRow created = await _db.transaction(() async {
      final String entryNo = await _numbers.next(
        'purchase',
        prepared.draftDate,
      );
      final PurchaseInvoiceRow purchase = await _purchases.insertPurchase(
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
          createdBy: actor.id,
          createdAt: isoTimestamp(_clock()),
        ),
      );

      final List<PurchaseInvoiceItemRow> insertedLines =
          await insertPurchaseLinesAndApplyStock(
            purchaseRepo: _purchases,
            stockService: _stock,
            purchaseId: purchase.id,
            entryNo: entryNo,
            dateIso: dateIso,
            lines: prepared.lines,
          );

      if (draft.updateItemPrices) {
        await applyUpdatedItemCosts(
          itemRepo: _items,
          audit: _audit,
          lines: prepared.lines,
        );
      }

      await _audit.log(
        'purchase_created',
        'purchase_invoices',
        purchase.id,
        newJson: jsonEncode(purchaseAuditMap(purchase, insertedLines)),
      );
      return purchase;
    });

    AppLogger.info(
      'purchases',
      'Purchase created id=${created.id} lines=${prepared.lines.length}',
    );
    return created;
  }

  /// Edits an active purchase in place without modifying item purchase prices.
  /// Needs [Permission.editCancelPurchase].
  Future<PurchaseInvoiceRow> update(
    int id,
    PurchaseDraft draft, {
    bool confirmClockWarning = false,
  }) async {
    Session.requirePermission(Permission.editCancelPurchase);
    final AppUser actor = Session.requireUser();
    final PurchaseInvoiceRow existing = await requireActivePurchase(
      _purchases,
      id,
    );
    final List<PurchaseInvoiceItemRow> oldLines = await _purchases.findLines(
      id,
    );

    final PreparedPurchase prepared = await _prepare(draft, actor: actor);
    validateSameDocumentFy(existing.invoiceDate, prepared.draftDate);
    checkDocumentClockGuard(
      latestActiveDateIso: await _purchases.latestActiveDate(),
      today: _clock(),
      actor: actor,
      confirmClockWarning: confirmClockWarning,
    );

    final bool allowNegative = await _settings.getBool('allow_negative_stock');
    final String dateIso = isoDate(prepared.draftDate);
    final String reverseDateIso = isoDate(dateOnly(_clock()));
    final Set<int> touchedItemIds = <int>{
      for (final PurchaseInvoiceItemRow l in oldLines) l.itemId,
      for (final PreparedPurchaseLine l in prepared.lines) l.item.id,
    };

    final PurchaseInvoiceRow updated = await _db.transaction(() async {
      await reversePurchaseStock(
        stockService: _stock,
        purchaseId: id,
        lines: oldLines,
        dateIso: reverseDateIso,
        note: 'Edit ${existing.entryNo}',
        allowNegative: true,
      );
      await _purchases.deleteLinesByPurchaseId(id);

      final List<PurchaseInvoiceItemRow> newLines =
          await insertPurchaseLinesAndApplyStock(
            purchaseRepo: _purchases,
            stockService: _stock,
            purchaseId: id,
            entryNo: existing.entryNo,
            dateIso: dateIso,
            lines: prepared.lines,
            allowNegative: true,
          );

      await verifyPurchaseEditFinalStock(
        itemRepo: _items,
        touchedItemIds: touchedItemIds,
        allowNegativeStock: allowNegative,
      );

      final PurchaseInvoiceRow nextHeader = await updatePreparedPurchaseHeader(
        purchaseRepo: _purchases,
        purchaseId: id,
        dateIso: dateIso,
        prepared: prepared,
      );

      await _audit.log(
        'purchase_updated',
        'purchase_invoices',
        id,
        oldJson: jsonEncode(purchaseAuditMap(existing, oldLines)),
        newJson: jsonEncode(purchaseAuditMap(nextHeader, newLines)),
      );
      return nextHeader;
    });

    AppLogger.info('purchases', 'Purchase updated id=$id');
    return updated;
  }

  /// Cancels an active purchase, reverses stock (unless already sold), and records [reason].
  /// Needs [Permission.editCancelPurchase].
  Future<void> cancel(int id, String reason) async {
    Session.requirePermission(Permission.editCancelPurchase);
    final AppUser actor = Session.requireUser();
    final String trimmedReason = validateDocumentCancelReason(reason);
    final PurchaseInvoiceRow existing = await requireActivePurchase(
      _purchases,
      id,
    );
    final List<PurchaseInvoiceItemRow> lines = await _purchases.findLines(id);
    final bool allowNegative = await _settings.getBool('allow_negative_stock');
    await verifyPurchaseCancelStock(
      itemRepo: _items,
      lines: lines,
      allowNegativeStock: allowNegative,
    );

    final String updatedNotes = appendDocumentCancelReason(
      existing.notes,
      trimmedReason,
    );
    final DateTime now = _clock();

    await _db.transaction(() async {
      await reversePurchaseStock(
        stockService: _stock,
        purchaseId: id,
        lines: lines,
        dateIso: isoDate(dateOnly(now)),
        note: 'Cancelled ${existing.entryNo}',
        allowNegative: allowNegative,
      );
      await _purchases.markCancelled(
        id,
        cancelledBy: actor.id,
        cancelledAt: isoTimestamp(now),
        notes: updatedNotes,
      );
      await _audit.log(
        'purchase_cancelled',
        'purchase_invoices',
        id,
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
    });

    AppLogger.info('purchases', 'Purchase cancelled id=$id');
  }

  Future<PreparedPurchase> _prepare(
    PurchaseDraft draft, {
    required AppUser actor,
  }) => preparePurchaseDraft(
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
