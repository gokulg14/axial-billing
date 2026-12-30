import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database.dart';
import '../providers.dart';

/// Persists and queries rows in `backup_log`.
class BackupRepository {
  BackupRepository(this._db);

  final AppDatabase _db;

  /// Appends a backup or failure entry into `backup_log`.
  Future<int> insertLog({
    required String path,
    required String backupType,
    required String status,
    required String createdAt,
  }) {
    return _db
        .into(_db.backupLog)
        .insert(
          BackupLogCompanion.insert(
            path: path,
            backupType: backupType,
            status: status,
            createdAt: createdAt,
          ),
        );
  }

  /// Returns recent backup log entries ordered newest first.
  Future<List<BackupLogRow>> listLogs({int limit = 50}) {
    return (_db.select(_db.backupLog)
          ..orderBy(<OrderingTerm Function($BackupLogTable)>[
            ($BackupLogTable t) => OrderingTerm.desc(t.createdAt),
            ($BackupLogTable t) => OrderingTerm.desc(t.id),
          ])
          ..limit(limit))
        .get();
  }

  /// Returns the latest successful (`status = 'ok'`) backup entry, if any.
  Future<BackupLogRow?> latestSuccessfulBackup() {
    return (_db.select(_db.backupLog)
          ..where(($BackupLogTable t) => t.status.equals('ok'))
          ..orderBy(<OrderingTerm Function($BackupLogTable)>[
            ($BackupLogTable t) => OrderingTerm.desc(t.createdAt),
            ($BackupLogTable t) => OrderingTerm.desc(t.id),
          ])
          ..limit(1))
        .getSingleOrNull();
  }
}

/// Provides [BackupRepository] backed by [appDatabaseProvider].
final Provider<BackupRepository> backupRepositoryProvider =
    Provider<BackupRepository>(
      (Ref ref) => BackupRepository(ref.watch(appDatabaseProvider)),
    );
