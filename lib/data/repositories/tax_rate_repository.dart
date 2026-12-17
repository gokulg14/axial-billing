import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database.dart';
import '../providers.dart';

/// Persistence layer for GST `tax_rates`.
class TaxRateRepository {
  TaxRateRepository(this._db);

  final AppDatabase _db;

  /// Lists tax rates ordered by percentage ascending, then id.
  Future<List<TaxRateRow>> list({bool activeOnly = true}) {
    final SimpleSelectStatement<$TaxRatesTable, TaxRateRow> query = _db.select(
      _db.taxRates,
    );
    if (activeOnly) {
      query.where(($TaxRatesTable t) => t.isActive.equals(1));
    }
    query.orderBy(<OrderingTerm Function($TaxRatesTable)>[
      ($TaxRatesTable t) => OrderingTerm.asc(t.percentX100),
      ($TaxRatesTable t) => OrderingTerm.asc(t.id),
    ]);
    return query.get();
  }

  /// Streams tax rates ordered by percentage ascending, then id.
  Stream<List<TaxRateRow>> watchAll({bool activeOnly = false}) {
    final SimpleSelectStatement<$TaxRatesTable, TaxRateRow> query = _db.select(
      _db.taxRates,
    );
    if (activeOnly) {
      query.where(($TaxRatesTable t) => t.isActive.equals(1));
    }
    query.orderBy(<OrderingTerm Function($TaxRatesTable)>[
      ($TaxRatesTable t) => OrderingTerm.asc(t.percentX100),
      ($TaxRatesTable t) => OrderingTerm.asc(t.id),
    ]);
    return query.watch();
  }

  /// Returns a tax rate by [id], or `null` if missing.
  Future<TaxRateRow?> findById(int id) {
    return (_db.select(
      _db.taxRates,
    )..where(($TaxRatesTable t) => t.id.equals(id))).getSingleOrNull();
  }

  /// Returns an active rate with [percentX100], optionally excluding [excludeId].
  Future<TaxRateRow?> findActiveByPercent(int percentX100, {int? excludeId}) {
    final SimpleSelectStatement<$TaxRatesTable, TaxRateRow> query =
        _db.select(_db.taxRates)..where(
          ($TaxRatesTable t) =>
              t.isActive.equals(1) & t.percentX100.equals(percentX100),
        );
    if (excludeId != null) {
      query.where(($TaxRatesTable t) => t.id.equals(excludeId).not());
    }
    return query.getSingleOrNull();
  }

  /// Returns the count of currently active tax rates.
  Future<int> countActive() async {
    final List<TaxRateRow> active = await list(activeOnly: true);
    return active.length;
  }

  /// Inserts a new active tax rate and returns the created row.
  Future<TaxRateRow> insert(String name, int percentX100) async {
    final int id = await _db
        .into(_db.taxRates)
        .insert(
          TaxRatesCompanion.insert(
            name: name,
            percentX100: percentX100,
            isActive: const Value<int>(1),
          ),
        );
    return (await findById(id))!;
  }

  /// Updates [id]'s [name] and [percentX100].
  Future<void> updateRate(int id, String name, int percentX100) {
    return (_db.update(
      _db.taxRates,
    )..where(($TaxRatesTable t) => t.id.equals(id))).write(
      TaxRatesCompanion(
        name: Value<String>(name),
        percentX100: Value<int>(percentX100),
      ),
    );
  }

  /// Sets [id]'s active flag.
  Future<void> setActive(int id, bool active) {
    return (_db.update(_db.taxRates)
          ..where(($TaxRatesTable t) => t.id.equals(id)))
        .write(TaxRatesCompanion(isActive: Value<int>(active ? 1 : 0)));
  }
}

/// Provides the application [TaxRateRepository].
final Provider<TaxRateRepository> taxRateRepositoryProvider =
    Provider<TaxRateRepository>(
      (Ref ref) => TaxRateRepository(ref.watch(appDatabaseProvider)),
    );
