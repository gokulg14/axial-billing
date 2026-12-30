import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database.dart';
import '../providers.dart';

/// Persistence layer for inventory `items`.
class ItemRepository {
  ItemRepository(this._db);

  final AppDatabase _db;

  static final RegExp _axBarcodeRegex = RegExp(r'^AX([0-9]{8})$');

  /// Finds an item by [id], or `null` if missing.
  Future<ItemRow?> findById(int id) {
    return (_db.select(
      _db.items,
    )..where(($ItemsTable t) => t.id.equals(id))).getSingleOrNull();
  }

  /// Fetches all items matching [ids] in one query.
  Future<List<ItemRow>> findByIds(List<int> ids) async {
    if (ids.isEmpty) {
      return <ItemRow>[];
    }
    return (_db.select(
      _db.items,
    )..where(($ItemsTable t) => t.id.isIn(ids))).get();
  }

  /// Finds an item by exact [barcode] across active or all items.
  Future<ItemRow?> findByBarcode(
    String barcode, {
    bool activeOnly = true,
    int? excludeId,
  }) {
    final SimpleSelectStatement<$ItemsTable, ItemRow> query = _db.select(
      _db.items,
    )..where(($ItemsTable t) => t.barcode.equals(barcode));
    if (activeOnly) {
      query.where(($ItemsTable t) => t.isActive.equals(1));
    }
    if (excludeId != null) {
      query.where(($ItemsTable t) => t.id.equals(excludeId).not());
    }
    return query.getSingleOrNull();
  }

  /// Finds an item matching [code] case-insensitively across ALL items (for uniqueness).
  Future<ItemRow?> findAnyByCodeCaseInsensitive(
    String code, {
    int? excludeId,
  }) async {
    final List<Variable<Object>> vars = <Variable<Object>>[
      Variable<String>(code.toLowerCase()),
      if (excludeId != null) Variable<int>(excludeId),
    ];
    final String extra = excludeId != null ? ' AND id != ?' : '';
    final List<QueryRow> rows = await _db
        .customSelect(
          'SELECT * FROM items WHERE code IS NOT NULL '
          'AND LOWER(code) = ?$extra LIMIT 1',
          variables: vars,
          readsFrom: <ResultSetImplementation<dynamic, dynamic>>{_db.items},
        )
        .get();
    if (rows.isEmpty) {
      return null;
    }
    return _db.items.map(rows.first.data);
  }

  /// Returns the highest numeric suffix among barcodes matching `^AX[0-9]{8}$`, or `0`.
  Future<int> highestAxBarcodeNumber() async {
    final List<QueryRow> rows = await _db
        .customSelect(
          "SELECT barcode FROM items WHERE barcode LIKE 'AX________'",
          readsFrom: <ResultSetImplementation<dynamic, dynamic>>{_db.items},
        )
        .get();
    int highest = 0;
    for (final QueryRow row in rows) {
      final String barcode = row.read<String>('barcode');
      final RegExpMatch? match = _axBarcodeRegex.firstMatch(barcode);
      if (match != null) {
        final int val = int.parse(match.group(1)!);
        if (val > highest) {
          highest = val;
        }
      }
    }
    return highest;
  }

  /// Inserts a new item row and returns it.
  Future<ItemRow> insert(ItemsCompanion companion) async {
    final int id = await _db.into(_db.items).insert(companion);
    return (await findById(id))!;
  }

  /// Updates an existing item row's editable master fields (`stockQtyMilli` untouched).
  Future<ItemRow> updateFields(
    int id, {
    required String name,
    required String? code,
    required String barcode,
    required String hsn,
    required String unit,
    required int purchasePrice,
    required int sellingPrice,
    required int mrp,
    required int taxRateId,
    required int reorderLevelMilli,
  }) async {
    await (_db.update(
      _db.items,
    )..where(($ItemsTable t) => t.id.equals(id))).write(
      ItemsCompanion(
        name: Value<String>(name),
        code: Value<String?>(code),
        barcode: Value<String>(barcode),
        hsn: Value<String>(hsn),
        unit: Value<String>(unit),
        purchasePrice: Value<int>(purchasePrice),
        sellingPrice: Value<int>(sellingPrice),
        mrp: Value<int>(mrp),
        taxRateId: Value<int>(taxRateId),
        reorderLevelMilli: Value<int>(reorderLevelMilli),
      ),
    );
    return (await findById(id))!;
  }

  /// Updates [id]'s active status.
  Future<void> setActive(int id, bool active) {
    return (_db.update(_db.items)..where(($ItemsTable t) => t.id.equals(id)))
        .write(ItemsCompanion(isActive: Value<int>(active ? 1 : 0)));
  }

  /// Sets [id]'s `stock_qty_milli` (only called by `StockService`).
  Future<void> setStockQtyMilli(int id, int newStockQtyMilli) {
    return (_db.update(_db.items)..where(($ItemsTable t) => t.id.equals(id)))
        .write(ItemsCompanion(stockQtyMilli: Value<int>(newStockQtyMilli)));
  }

  /// Sets [id]'s `purchase_price` in paise.
  Future<void> setPurchasePrice(int id, int newPurchasePrice) {
    return (_db.update(_db.items)..where(($ItemsTable t) => t.id.equals(id)))
        .write(ItemsCompanion(purchasePrice: Value<int>(newPurchasePrice)));
  }

  /// Searches items by contains on name, prefix on code, and exact match on barcode.
  Future<List<ItemRow>> search(
    String text, {
    bool activeOnly = true,
    int limit = 50,
  }) async {
    final String trimmed = text.trim();
    final String activeClause = activeOnly ? 'is_active = 1' : '1 = 1';
    if (trimmed.isEmpty) {
      final List<QueryRow> rows = await _db
          .customSelect(
            'SELECT * FROM items WHERE $activeClause '
            'ORDER BY LOWER(name), name LIMIT ?',
            variables: <Variable<Object>>[Variable<int>(limit)],
            readsFrom: <ResultSetImplementation<dynamic, dynamic>>{_db.items},
          )
          .get();
      return rows.map((QueryRow r) => _db.items.map(r.data)).toList();
    }

    final String escapedLower = _escapeLike(trimmed.toLowerCase());
    final String nameLike = '%$escapedLower%';
    final String codeLike = '$escapedLower%';

    final List<QueryRow> rows = await _db
        .customSelect(
          'SELECT * FROM items WHERE $activeClause AND ('
          r"LOWER(name) LIKE ? ESCAPE '\' "
          r"OR (code IS NOT NULL AND LOWER(code) LIKE ? ESCAPE '\') "
          'OR barcode = ?) '
          'ORDER BY CASE WHEN barcode = ? THEN 0 ELSE 1 END, LOWER(name), name '
          'LIMIT ?',
          variables: <Variable<Object>>[
            Variable<String>(nameLike),
            Variable<String>(codeLike),
            Variable<String>(trimmed),
            Variable<String>(trimmed),
            Variable<int>(limit),
          ],
          readsFrom: <ResultSetImplementation<dynamic, dynamic>>{_db.items},
        )
        .get();
    return rows.map((QueryRow r) => _db.items.map(r.data)).toList();
  }

  /// Returns active items whose stock is at or below a positive reorder level.
  Future<List<ItemRow>> lowStock() async {
    final List<QueryRow> rows = await _db
        .customSelect(
          'SELECT * FROM items '
          'WHERE is_active = 1 AND reorder_level_milli > 0 '
          'AND stock_qty_milli <= reorder_level_milli '
          'ORDER BY LOWER(name), name',
          readsFrom: <ResultSetImplementation<dynamic, dynamic>>{_db.items},
        )
        .get();
    return rows.map((QueryRow r) => _db.items.map(r.data)).toList();
  }

  /// Returns all items (`id` sorted) for stock rebuild.
  Future<List<ItemRow>> listAll() => _db.select(_db.items).get();

  static String _escapeLike(String input) {
    return input
        .replaceAll(r'\', r'\\')
        .replaceAll('%', r'\%')
        .replaceAll('_', r'\_');
  }
}

/// Provides the application [ItemRepository].
final Provider<ItemRepository> itemRepositoryProvider =
    Provider<ItemRepository>(
      (Ref ref) => ItemRepository(ref.watch(appDatabaseProvider)),
    );
