import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database.dart';
import '../providers.dart';

/// Persistence layer for immutable `stock_movements` rows.
class StockRepository {
  StockRepository(this._db);

  final AppDatabase _db;

  /// Inserts a movement record and returns its row id.
  Future<int> insertMovement({
    required int itemId,
    required String moveDate,
    required int qtyInMilli,
    required int qtyOutMilli,
    required String refType,
    int? refId,
    required String note,
  }) {
    return _db
        .into(_db.stockMovements)
        .insert(
          StockMovementsCompanion.insert(
            itemId: itemId,
            moveDate: moveDate,
            qtyInMilli: Value<int>(qtyInMilli),
            qtyOutMilli: Value<int>(qtyOutMilli),
            refType: refType,
            refId: Value<int?>(refId),
            note: note,
          ),
        );
  }

  /// Returns all movements for [itemId] ordered chronologically (`id ASC`).
  Future<List<StockMovementRow>> listChronological(int itemId) {
    return (_db.select(_db.stockMovements)
          ..where(($StockMovementsTable m) => m.itemId.equals(itemId))
          ..orderBy(<OrderingTerm Function($StockMovementsTable)>[
            ($StockMovementsTable m) => OrderingTerm.asc(m.id),
          ]))
        .get();
  }

  /// Computes `SUM(qty_in_milli - qty_out_milli)` grouped by `item_id`.
  Future<Map<int, int>> sumNetByItem() async {
    final List<QueryRow> rows = await _db
        .customSelect(
          'SELECT item_id, COALESCE(SUM(qty_in_milli - qty_out_milli), 0) AS net '
          'FROM stock_movements GROUP BY item_id',
          readsFrom: <ResultSetImplementation<dynamic, dynamic>>{
            _db.stockMovements,
          },
        )
        .get();
    return <int, int>{
      for (final QueryRow row in rows)
        row.read<int>('item_id'): row.read<int>('net'),
    };
  }
}

/// Provides the application [StockRepository].
final Provider<StockRepository> stockRepositoryProvider =
    Provider<StockRepository>(
      (Ref ref) => StockRepository(ref.watch(appDatabaseProvider)),
    );
