import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database.dart';
import '../providers.dart';

/// Joined row from `audit_log` with optional matching user display name.
class AuditLogEntry {
  const AuditLogEntry({required this.row, required this.userName});

  final AuditLogRow row;
  final String? userName;
}

/// Read-only queries against `audit_log`.
class AuditRepository {
  const AuditRepository(this._db);

  final AppDatabase _db;

  /// Lists newest-first audit entries matching optional ISO date bounds and [userId].
  Future<List<AuditLogEntry>> listEntries({
    String? from,
    String? to,
    int? userId,
    int limit = 500,
  }) async {
    final JoinedSelectStatement<HasResultSet, dynamic> query = _db
        .select(_db.auditLog)
        .join(<Join<HasResultSet, dynamic>>[
          leftOuterJoin(_db.users, _db.users.id.equalsExp(_db.auditLog.userId)),
        ]);

    if (from != null && from.isNotEmpty) {
      query.where(
        _db.auditLog.createdAt.isBiggerOrEqualValue('${from}T00:00:00'),
      );
    }
    if (to != null && to.isNotEmpty) {
      query.where(
        _db.auditLog.createdAt.isSmallerOrEqualValue('${to}T23:59:59'),
      );
    }
    if (userId != null) {
      query.where(_db.auditLog.userId.equals(userId));
    }

    query
      ..orderBy(<OrderingTerm>[
        OrderingTerm.desc(_db.auditLog.createdAt),
        OrderingTerm.desc(_db.auditLog.id),
      ])
      ..limit(limit);

    final List<TypedResult> rows = await query.get();
    return <AuditLogEntry>[
      for (final TypedResult r in rows)
        AuditLogEntry(
          row: r.readTable(_db.auditLog),
          userName: r.readTableOrNull(_db.users)?.fullName,
        ),
    ];
  }
}

/// Provides [AuditRepository] backed by [appDatabaseProvider].
final Provider<AuditRepository> auditRepositoryProvider =
    Provider<AuditRepository>(
      (Ref ref) => AuditRepository(ref.watch(appDatabaseProvider)),
    );
