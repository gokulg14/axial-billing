import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/session/session.dart';
import '../data/database.dart';
import '../data/providers.dart';

/// Records immutable audit trail entries in `audit_log`.
class AuditService {
  AuditService(this._db, {this._currentUserId});

  final AppDatabase _db;
  final int? Function()? _currentUserId;

  /// Inserts an audit entry for [action] on [entity]; joins any active transaction.
  Future<void> log(
    String action,
    String entity,
    int? entityId, {
    String? oldJson,
    String? newJson,
  }) async {
    final DateTime now = DateTime.now();
    final String createdAt = _localIsoTimestamp(now);
    await _db
        .into(_db.auditLog)
        .insert(
          AuditLogCompanion.insert(
            userId: Value<int?>(_currentUserId?.call()),
            action: action,
            entity: entity,
            entityId: Value<int?>(entityId),
            oldJson: Value<String?>(oldJson),
            newJson: Value<String?>(newJson),
            createdAt: createdAt,
          ),
        );
  }

  static String _localIsoTimestamp(DateTime dt) {
    final String y = dt.year.toString().padLeft(4, '0');
    final String m = dt.month.toString().padLeft(2, '0');
    final String d = dt.day.toString().padLeft(2, '0');
    final String hh = dt.hour.toString().padLeft(2, '0');
    final String mm = dt.minute.toString().padLeft(2, '0');
    final String ss = dt.second.toString().padLeft(2, '0');
    return '$y-$m-$d'
        'T'
        '$hh:$mm:$ss';
  }
}

/// Provides the application [AuditService] wired to [Session.current].
final Provider<AuditService> auditServiceProvider = Provider<AuditService>(
  (Ref ref) => AuditService(
    ref.watch(appDatabaseProvider),
    currentUserId: () => Session.current?.id,
  ),
);
