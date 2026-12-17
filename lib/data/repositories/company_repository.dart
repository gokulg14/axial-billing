import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database.dart';
import '../providers.dart';

/// Persistence layer for the single `company` row (`id = 1`).
class CompanyRepository {
  CompanyRepository(this._db);

  final AppDatabase _db;

  /// Returns the singleton company row (`id = 1`), or `null` if not created.
  Future<CompanyRow?> get() {
    return (_db.select(
      _db.company,
    )..where(($CompanyTable c) => c.id.equals(1))).getSingleOrNull();
  }

  /// Streams the singleton company row (`id = 1`).
  Stream<CompanyRow?> watch() {
    return (_db.select(
      _db.company,
    )..where(($CompanyTable c) => c.id.equals(1))).watchSingleOrNull();
  }

  /// Inserts or replaces the singleton company row (`id = 1`).
  Future<void> upsert(CompanyCompanion entry) {
    return _db.into(_db.company).insertOnConflictUpdate(entry);
  }
}

/// Provides the application [CompanyRepository].
final Provider<CompanyRepository> companyRepositoryProvider =
    Provider<CompanyRepository>(
      (Ref ref) => CompanyRepository(ref.watch(appDatabaseProvider)),
    );
