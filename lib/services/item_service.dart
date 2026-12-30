import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/item_models.dart';
import '../core/constants/item_validation.dart';
import '../core/errors/app_exception.dart';
import '../core/logging/app_logger.dart';
import '../core/session/permission.dart';
import '../core/session/session.dart';
import '../core/utils/dates.dart';
import '../data/database.dart';
import '../data/providers.dart';
import '../data/repositories/item_repository.dart';
import '../data/repositories/tax_rate_repository.dart';
import 'audit_service.dart';
import 'stock_service.dart';

export '../core/constants/item_models.dart';

/// Manages inventory items, barcode generation, search, low-stock queries, and stock adjustments.
class ItemService {
  ItemService(
    this._db,
    this._items,
    this._taxRates,
    this._stockService,
    this._audit, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final ItemRepository _items;
  final TaxRateRepository _taxRates;
  final StockService _stockService;
  final AuditService _audit;
  final DateTime Function() _clock;

  /// Creates a new item (with optional opening stock movement and AX barcode). Needs [Permission.editItems].
  Future<ItemRow> create(ItemInput input) async {
    Session.requirePermission(Permission.editItems);

    final TaxRateRow taxRate = await _requireTaxRate(
      input.taxRateId,
      requireActive: true,
    );
    final ValidatedItem v = validateItemInput(input, taxRate.percentX100);

    final ItemRow created = await _db.transaction(() async {
      await _ensureUniqueCode(v.code);
      final String barcode = v.explicitBarcode ?? await _nextAxBarcode();
      await _ensureUniqueBarcode(barcode);

      final DateTime now = _clock();
      final ItemRow inserted = await _items.insert(
        ItemsCompanion.insert(
          name: v.name,
          code: Value<String?>(v.code),
          barcode: barcode,
          hsn: v.hsn,
          unit: v.unit,
          purchasePrice: input.purchasePrice,
          sellingPrice: input.sellingPrice,
          mrp: input.mrp,
          taxRateId: input.taxRateId,
          stockQtyMilli: const Value<int>(0),
          reorderLevelMilli: Value<int>(v.reorderLevelMilli),
          isActive: const Value<int>(1),
          createdAt: isoTimestamp(now),
        ),
      );

      ItemRow result = inserted;
      if (v.openingStockMilli > 0) {
        await _stockService.applyMovement(
          itemId: inserted.id,
          date: isoDate(now),
          qtyInMilli: v.openingStockMilli,
          refType: 'opening',
          refId: inserted.id,
          note: 'Opening stock',
        );
        result = (await _items.findById(inserted.id))!;
      }

      await _audit.log(
        'item_created',
        'items',
        inserted.id,
        newJson: jsonEncode(itemAuditMap(result)),
      );
      return result;
    });

    AppLogger.info('items', 'Item created id=${created.id}');
    return created;
  }

  /// Updates an existing item's details (opening stock cannot be changed). Needs [Permission.editItems].
  Future<ItemRow> update(int id, ItemInput input) async {
    Session.requirePermission(Permission.editItems);

    final ItemRow updated = await _db.transaction(() async {
      final ItemRow? existing = await _items.findById(id);
      if (existing == null) {
        throw const AppException('Item not found.', key: 'errItemNotFound');
      }

      final TaxRateRow taxRate = await _requireTaxRate(
        input.taxRateId,
        requireActive: existing.taxRateId != input.taxRateId,
      );
      final ValidatedItem v = validateItemInput(input, taxRate.percentX100);

      await _ensureUniqueCode(v.code, excludeId: id);
      final String barcode = v.explicitBarcode ?? await _nextAxBarcode();
      await _ensureUniqueBarcode(barcode, excludeId: id);

      final ItemRow saved = await _items.updateFields(
        id,
        name: v.name,
        code: v.code,
        barcode: barcode,
        hsn: v.hsn,
        unit: v.unit,
        purchasePrice: input.purchasePrice,
        sellingPrice: input.sellingPrice,
        mrp: input.mrp,
        taxRateId: input.taxRateId,
        reorderLevelMilli: v.reorderLevelMilli,
      );

      await _audit.log(
        'item_updated',
        'items',
        id,
        oldJson: jsonEncode(itemAuditMap(existing)),
        newJson: jsonEncode(itemAuditMap(saved)),
      );
      return saved;
    });

    AppLogger.info('items', 'Item updated id=$id');
    return updated;
  }

  /// Activates or deactivates an item. Needs [Permission.editItems].
  Future<void> setActive(int id, bool active) async {
    Session.requirePermission(Permission.editItems);

    await _db.transaction(() async {
      final ItemRow? existing = await _items.findById(id);
      if (existing == null) {
        throw const AppException('Item not found.', key: 'errItemNotFound');
      }
      if ((existing.isActive == 1) == active) {
        return;
      }
      await _items.setActive(id, active);
      await _audit.log(
        active ? 'item_enabled' : 'item_disabled',
        'items',
        id,
        oldJson: jsonEncode(<String, Object?>{'is_active': existing.isActive}),
        newJson: jsonEncode(<String, Object?>{'is_active': active ? 1 : 0}),
      );
    });
    AppLogger.info('items', 'Item active=$active id=$id');
  }

  /// Searches items by name (contains), code (prefix), or exact barcode. Needs [Permission.viewItems].
  Future<List<ItemRow>> search(
    String text, {
    bool activeOnly = true,
    int limit = 50,
  }) {
    Session.requirePermission(Permission.viewItems);
    return _items.search(text, activeOnly: activeOnly, limit: limit);
  }

  /// Returns an active item with exact [barcode], or `null`. Needs [Permission.viewItems].
  Future<ItemRow?> findByBarcode(String barcode) {
    Session.requirePermission(Permission.viewItems);
    return _items.findByBarcode(barcode.trim(), activeOnly: true);
  }

  /// Returns the next sequential `AX` + 8-digit barcode. Needs [Permission.editItems].
  Future<String> generateBarcode() {
    Session.requirePermission(Permission.editItems);
    return _nextAxBarcode();
  }

  /// Lists active items with `reorder_level_milli > 0` and `stock_qty_milli <= reorder_level_milli`. Needs [Permission.viewItems].
  Future<List<ItemRow>> lowStock() {
    Session.requirePermission(Permission.viewItems);
    return _items.lowStock();
  }

  /// Fetches items for [ids] preserving input order for found items. Needs [Permission.viewItems].
  Future<List<ItemRow>> getByIds(List<int> ids) async {
    Session.requirePermission(Permission.viewItems);
    if (ids.isEmpty) {
      return <ItemRow>[];
    }
    final List<ItemRow> rows = await _items.findByIds(ids);
    final Map<int, ItemRow> byId = <int, ItemRow>{
      for (final ItemRow r in rows) r.id: r,
    };
    return <ItemRow>[
      for (final int id in ids)
        if (byId.containsKey(id)) byId[id]!,
    ];
  }

  /// Adjusts an item's stock level to [newQtyMilli] with a required [note]. Needs [Permission.editItems].
  Future<void> adjustStock(int itemId, int newQtyMilli, String note) =>
      _stockService.adjustStock(itemId, newQtyMilli, note);

  /// Returns stock movements for [itemId] ordered newest first with running balance. Needs [Permission.viewItems].
  Future<List<StockMovementEntry>> movements(int itemId) =>
      _stockService.movements(itemId);

  Future<void> _ensureUniqueCode(String? code, {int? excludeId}) async {
    if (code == null) {
      return;
    }
    final ItemRow? dup = await _items.findAnyByCodeCaseInsensitive(
      code,
      excludeId: excludeId,
    );
    if (dup != null) {
      throw const AppException(
        'This item code is already used.',
        key: 'errDuplicateItemCode',
      );
    }
  }

  Future<void> _ensureUniqueBarcode(String barcode, {int? excludeId}) async {
    final ItemRow? dup = await _items.findByBarcode(
      barcode,
      activeOnly: false,
      excludeId: excludeId,
    );
    if (dup != null) {
      throw AppException(
        'This barcode is already used by ${dup.name}.',
        key: 'errDuplicateBarcode',
        params: <String, String>{'item': dup.name},
      );
    }
  }

  Future<String> _nextAxBarcode() async {
    final int nextNum = await _items.highestAxBarcodeNumber() + 1;
    return 'AX${nextNum.toString().padLeft(8, '0')}';
  }

  Future<TaxRateRow> _requireTaxRate(
    int taxRateId, {
    required bool requireActive,
  }) async {
    final TaxRateRow? rate = await _taxRates.findById(taxRateId);
    if (rate == null || (requireActive && rate.isActive != 1)) {
      throw const AppException(
        'Select an active tax rate.',
        key: 'errInvalidSettingValue',
      );
    }
    return rate;
  }
}

/// Provides the application [ItemService].
final Provider<ItemService> itemServiceProvider = Provider<ItemService>(
  (Ref ref) => ItemService(
    ref.watch(appDatabaseProvider),
    ref.watch(itemRepositoryProvider),
    ref.watch(taxRateRepositoryProvider),
    ref.watch(stockServiceProvider),
    ref.watch(auditServiceProvider),
  ),
);
