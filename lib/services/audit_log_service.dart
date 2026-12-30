import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/errors/app_exception.dart';
import '../core/session/app_user.dart';
import '../core/session/permission.dart';
import '../core/session/role.dart';
import '../core/session/session.dart';
import '../core/utils/dates.dart';
import '../data/database.dart';
import '../data/repositories/audit_repository.dart';
import '../data/repositories/user_repository.dart';

export '../data/repositories/audit_repository.dart' show AuditLogEntry;

/// Reads immutable audit trail entries and filter user lists.
class AuditLogService {
  AuditLogService(this._repo, this._userRepo);

  final AuditRepository _repo;
  final UserRepository _userRepo;

  /// Lists newest-first audit entries (up to 500 by default). Needs [Permission.viewAuditLog].
  Future<List<AuditLogEntry>> listEntries({
    String? from,
    String? to,
    int? userId,
    int limit = 500,
  }) async {
    Session.requirePermission(Permission.viewAuditLog);
    final String? cleanFrom = from?.trim().isEmpty ?? true
        ? null
        : from!.trim();
    final String? cleanTo = to?.trim().isEmpty ?? true ? null : to!.trim();
    if (cleanFrom != null && !isValidIsoDate(cleanFrom)) {
      throw const AppException(
        'Invalid start date.',
        key: 'errInvalidDateRange',
      );
    }
    if (cleanTo != null && !isValidIsoDate(cleanTo)) {
      throw const AppException('Invalid end date.', key: 'errInvalidDateRange');
    }
    if (cleanFrom != null &&
        cleanTo != null &&
        cleanFrom.compareTo(cleanTo) > 0) {
      throw const AppException(
        'Start date cannot be after end date.',
        key: 'errInvalidDateRange',
      );
    }
    final int safeLimit = limit <= 0 ? 1 : (limit > 500 ? 500 : limit);
    return _repo.listEntries(
      from: cleanFrom,
      to: cleanTo,
      userId: userId,
      limit: safeLimit,
    );
  }

  /// Lists users eligible for the audit user dropdown. Needs [Permission.viewAuditLog].
  Future<List<UserRow>> listFilterUsers() async {
    Session.requirePermission(Permission.viewAuditLog);
    final AppUser current = Session.requireUser();
    return _userRepo.listAll(includeOwners: current.role == Role.owner);
  }
}

/// Provides the application [AuditLogService].
final Provider<AuditLogService> auditLogServiceProvider =
    Provider<AuditLogService>(
      (Ref ref) => AuditLogService(
        ref.watch(auditRepositoryProvider),
        ref.watch(userRepositoryProvider),
      ),
    );
