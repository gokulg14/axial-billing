import 'dart:convert';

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
import '../data/repositories/stock_repository.dart';
import 'audit_service.dart';

/// Updates item stock levels exclusively through immutable `stock_movements` ledger rows.
class StockService {
  StockService(
    this._db,
    this._items,
    this._stock,
    this._audit, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final ItemRepository _items;
  final StockRepository _stock;
  final AuditService _audit;
  final DateTime Function() _clock;

  /// Records a stock movement and atomically updates `items.stock_qty_milli`.
  /// Joins any active transaction as a savepoint. No permission check here;
  /// callers (`SalesService`, `PurchaseService`, `ItemService.adjustStock`) enforce permissions.
  Future<int> applyMovement({
    required int itemId,
    required String date,
    int qtyInMilli = 0,
    int qtyOutMilli = 0,
    required String refType,
    int? refId,
    String note = '',
    bool allowNegative = false,
  }) async {
    final bool hasIn = qtyInMilli > 0;
    final bool hasOut = qtyOutMilli > 0;
    if (qtyInMilli < 0 || qtyOutMilli < 0 || hasIn == hasOut) {
      throw const AppException(
        'Quantity must be more than zero.',
        key: 'errQtyZero',
      );
    }

    return _db.transaction(() async {
      final ItemRow? item = await _items.findById(itemId);
      if (item == null) {
        throw const AppException('Item not found.', key: 'errItemNotFound');
      }

      final int delta = qtyInMilli - qtyOutMilli;
      final int updatedQty = item.stockQtyMilli + delta;
      if (!allowNegative && updatedQty < 0) {
        throw AppException(
          'Not enough stock for ${item.name}.',
          key: 'errNotEnoughStock',
          params: <String, String>{'item': item.name},
        );
      }

      await _stock.insertMovement(
        itemId: itemId,
        moveDate: date,
        qtyInMilli: qtyInMilli,
        qtyOutMilli: qtyOutMilli,
        refType: refType,
        refId: refId,
        note: note.trim(),
      );
      await _items.setStockQtyMilli(itemId, updatedQty);
      return updatedQty;
    });
  }

  /// Recomputes every item's `stock_qty_milli` from the sum of its movements. Needs [Permission.ownerTools].
  Future<int> rebuildStockTotals() async {
    Session.requirePermission(Permission.ownerTools);

    final int updatedCount = await _db.transaction(() async {
      final List<ItemRow> allItems = await _items.listAll();
      final Map<int, int> totals = await _stock.sumNetByItem();
      int changed = 0;
      for (final ItemRow item in allItems) {
        final int expectedQty = totals[item.id] ?? 0;
        if (item.stockQtyMilli != expectedQty) {
          await _items.setStockQtyMilli(item.id, expectedQty);
          changed++;
        }
      }
      await _audit.log(
        'stock_totals_rebuilt',
        'items',
        null,
        newJson: jsonEncode(<String, Object?>{
          'items_checked': allItems.length,
          'items_corrected': changed,
        }),
      );
      return changed;
    });

    AppLogger.info('stock', 'Rebuilt stock totals updated=$updatedCount');
    return updatedCount;
  }

  /// Adjusts an item's stock level to [newQtyMilli] with a required [note]. Needs [Permission.editItems].
  Future<void> adjustStock(int itemId, int newQtyMilli, String note) async {
    Session.requirePermission(Permission.editItems);

    final String cleanNote = validateRequiredNote(note);
    validateItemQtyMilli(newQtyMilli, allowZero: true);

    await _db.transaction(() async {
      final ItemRow? item = await _items.findById(itemId);
      if (item == null) {
        throw const AppException('Item not found.', key: 'errItemNotFound');
      }
      final int oldQty = item.stockQtyMilli;
      final int delta = newQtyMilli - oldQty;
      if (delta != 0) {
        await applyMovement(
          itemId: itemId,
          date: isoDate(_clock()),
          qtyInMilli: delta > 0 ? delta : 0,
          qtyOutMilli: delta < 0 ? -delta : 0,
          refType: 'adjust',
          refId: itemId,
          note: cleanNote,
        );
      }
      await _audit.log(
        'stock_adjusted',
        'items',
        itemId,
        oldJson: jsonEncode(<String, Object?>{'stock_qty_milli': oldQty}),
        newJson: jsonEncode(<String, Object?>{
          'stock_qty_milli': newQtyMilli,
          'note': cleanNote,
        }),
      );
    });

    AppLogger.info(
      'stock',
      'Adjusted stock itemId=$itemId newQty=$newQtyMilli',
    );
  }

  /// Returns stock movements for [itemId] ordered newest first with running balance. Needs [Permission.viewItems].
  Future<List<StockMovementEntry>> movements(int itemId) async {
    Session.requirePermission(Permission.viewItems);
    final List<StockMovementRow> chronological = await _stock.listChronological(
      itemId,
    );
    int balance = 0;
    final List<StockMovementEntry> entries = <StockMovementEntry>[];
    for (final StockMovementRow row in chronological) {
      balance += row.qtyInMilli - row.qtyOutMilli;
      entries.add(StockMovementEntry(movement: row, balanceMilli: balance));
    }
    return entries.reversed.toList();
  }
}

/// Provides the application [StockService].
final Provider<StockService> stockServiceProvider = Provider<StockService>(
  (Ref ref) => StockService(
    ref.watch(appDatabaseProvider),
    ref.watch(itemRepositoryProvider),
    ref.watch(stockRepositoryProvider),
    ref.watch(auditServiceProvider),
  ),
);
