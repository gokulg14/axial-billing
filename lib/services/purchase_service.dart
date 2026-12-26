import '../core/errors/app_exception.dart';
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
import 'purchase_create_helper.dart';
import 'purchase_models.dart';
import 'purchase_preparation.dart';
import 'purchase_stock_helpers.dart';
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

  /// Validates [draft] and computes GST line and invoice totals without requiring supplier/invNo or writing.
  /// Needs [Permission.createPurchase] (`purchase_by_user == 1` for User) or [Permission.viewPurchaseRegister].
  Future<PurchasePreview> preview(PurchaseDraft draft) async {
    final AppUser actor = Session.requireUser();
    if (!actor.role.can(Permission.viewPurchaseRegister)) {
      final bool purchaseByUser = await _settings.getBool('purchase_by_user');
      Session.requirePermission(
        Permission.createPurchase,
        purchaseByUser: purchaseByUser,
      );
    }
    return preparePurchasePreview(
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
    final PurchaseInvoiceRow created = await _db.transaction(
      () => executePurchaseCreate(
        numbers: _numbers,
        purchaseRepo: _purchases,
        stockService: _stock,
        itemRepo: _items,
        audit: _audit,
        prepared: prepared,
        actor: actor,
        now: _clock(),
        updateItemPrices: draft.updateItemPrices,
      ),
    );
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
    final Set<int> touchedItemIds = <int>{
      for (final PurchaseInvoiceItemRow l in oldLines) l.itemId,
      for (final PreparedPurchaseLine l in prepared.lines) l.item.id,
    };

    final PurchaseInvoiceRow updated = await _db.transaction(() async {
      return executePurchaseUpdate(
        purchaseRepo: _purchases,
        stockService: _stock,
        itemRepo: _items,
        audit: _audit,
        existing: existing,
        oldLines: oldLines,
        prepared: prepared,
        touchedItemIds: touchedItemIds,
        todayIso: isoDate(dateOnly(_clock())),
        draftDateIso: dateIso,
        allowNegativeStock: allowNegative,
      );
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
      await executePurchaseCancel(
        purchaseRepo: _purchases,
        stockService: _stock,
        audit: _audit,
        existing: existing,
        lines: lines,
        cancelledBy: actor.id,
        now: now,
        trimmedReason: trimmedReason,
        updatedNotes: updatedNotes,
        allowNegative: allowNegative,
      );
    });
    AppLogger.info('purchases', 'Purchase cancelled id=$id');
  }

  /// Loads a purchase entry header, line snapshots, and supplier details. Needs [Permission.viewPurchaseRegister].
  Future<PurchaseDetail> get(int id) async {
    Session.requirePermission(Permission.viewPurchaseRegister);
    final PurchaseInvoiceRow? purchase = await _purchases.findById(id);
    if (purchase == null) {
      throw const AppException('Invoice not found.', key: 'errInvoiceNotFound');
    }
    final List<PurchaseInvoiceItemRow> lines = await _purchases.findLines(id);
    final PartyRow? supplier = await _parties.findById(purchase.supplierId);
    if (supplier == null) {
      throw const AppException('Party not found.', key: 'errPartyNotFound');
    }
    return PurchaseDetail(purchase: purchase, lines: lines, supplier: supplier);
  }

  /// Searches and lists purchases ordered newest first. Needs [Permission.viewPurchaseRegister].
  Future<List<PurchaseListRow>> list({
    String? from,
    String? to,
    String? search,
    String? status,
    int limit = 200,
  }) async {
    Session.requirePermission(Permission.viewPurchaseRegister);
    final String? trimmedStatus = status?.trim();
    if (trimmedStatus != null &&
        trimmedStatus.isNotEmpty &&
        trimmedStatus != 'active' &&
        trimmedStatus != 'cancelled') {
      throw const AppException(
        'Invalid purchase status filter.',
        key: 'errInvalidSettingValue',
      );
    }
    return _purchases.listPurchases(
      from: from,
      to: to,
      search: search,
      status: trimmedStatus,
      limit: limit <= 0 ? 200 : limit,
    );
  }

  /// Checks whether an active purchase already uses [supplierInvoiceNo].
  /// Needs [Permission.viewPurchaseRegister] or [Permission.createPurchase] (`purchase_by_user == 1` for User).
  Future<bool> supplierInvoiceExists(
    int supplierId,
    String supplierInvoiceNo, {
    int? exceptId,
  }) async {
    final AppUser actor = Session.requireUser();
    if (!actor.role.can(Permission.viewPurchaseRegister)) {
      final bool purchaseByUser = await _settings.getBool('purchase_by_user');
      Session.requirePermission(
        Permission.createPurchase,
        purchaseByUser: purchaseByUser,
      );
    }
    return _purchases.supplierInvoiceExists(
      supplierId,
      supplierInvoiceNo,
      exceptId: exceptId,
    );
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
