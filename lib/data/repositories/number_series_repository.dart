import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database.dart';
import '../providers.dart';

/// Persistence layer for `number_series` rows keyed by `(doc_type, fy_label)`.
class NumberSeriesRepository {
  NumberSeriesRepository(this._db);

  final AppDatabase _db;

  /// Finds the row for [docType] and [fyLabel], or `null` if none exists yet.
  Future<NumberSeriesRow?> findSeries(String docType, String fyLabel) {
    return (_db.select(_db.numberSeries)..where(
          ($NumberSeriesTable t) =>
              t.docType.equals(docType) & t.fyLabel.equals(fyLabel),
        ))
        .getSingleOrNull();
  }

  /// Inserts a new number series row and returns its id.
  Future<int> insertSeries({
    required String docType,
    required String prefix,
    required String fyLabel,
    required int nextNo,
  }) {
    return _db
        .into(_db.numberSeries)
        .insert(
          NumberSeriesCompanion.insert(
            docType: docType,
            prefix: prefix,
            fyLabel: fyLabel,
            nextNo: nextNo,
          ),
        );
  }

  /// Updates [id]'s [prefix] and [nextNo].
  Future<void> updateSeries(
    int id, {
    required String prefix,
    required int nextNo,
  }) {
    return (_db.update(
      _db.numberSeries,
    )..where(($NumberSeriesTable t) => t.id.equals(id))).write(
      NumberSeriesCompanion(
        prefix: Value<String>(prefix),
        nextNo: Value<int>(nextNo),
      ),
    );
  }
}

/// Provides the application [NumberSeriesRepository].
final Provider<NumberSeriesRepository> numberSeriesRepositoryProvider =
    Provider<NumberSeriesRepository>(
      (Ref ref) => NumberSeriesRepository(ref.watch(appDatabaseProvider)),
    );
