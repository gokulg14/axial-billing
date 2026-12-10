import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/errors/app_exception.dart';
import '../core/logging/app_logger.dart';
import '../core/session/app_user.dart';
import '../core/session/permission.dart';
import '../core/session/role.dart';
import '../core/session/session.dart';
import '../core/session/user_validation.dart';
import '../data/database.dart';
import '../data/providers.dart';
import '../data/repositories/user_repository.dart';
import 'audit_service.dart';
import 'password_hasher.dart';

/// Manages user accounts while enforcing Admin and Owner role boundaries.
class UserService {
  UserService(
    this._db,
    this._users,
    this._hasher,
    this._audit, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final UserRepository _users;
  final PasswordHasher _hasher;
  final AuditService _audit;
  final DateTime Function() _clock;

  /// Lists visible users (Admin sees admins and users; Owner sees all). Needs [Permission.manageUsers].
  Future<List<AppUser>> listUsers() async {
    final AppUser actor = Session.requireUser();
    Session.requirePermission(Permission.manageUsers);
    final List<UserRow> rows = await _users.listAll(
      includeOwners: actor.role == Role.owner,
    );
    return rows.map(userRowToAppUser).toList();
  }

  /// Creates a new user account. Needs [Permission.manageUsers].
  Future<AppUser> createUser(
    String username,
    String fullName,
    String password,
    Role role,
  ) async {
    final AppUser actor = Session.requireUser();
    Session.requirePermission(Permission.manageUsers);

    if (actor.role == Role.admin && role != Role.user) {
      throw const AppException(
        'You are not allowed to do this.',
        key: 'errNotAllowed',
      );
    }

    final String normalized = validateAndNormalizeUsername(username);
    final String cleanName = validateFullName(fullName);
    validatePassword(password);

    final String hash = await _hasher.hash(password);
    final String nowIso = localIsoTimestamp(_clock());

    return _db.transaction(() async {
      if (await _users.findByUsername(normalized) != null) {
        throw const AppException(
          'This username is already taken.',
          key: 'errDuplicateUsername',
        );
      }

      final int id = await _users.insertUser(
        username: normalized,
        passwordHash: hash,
        fullName: cleanName,
        role: role,
        mustChangePassword: false,
        createdAt: nowIso,
      );

      await _audit.log(
        'user_created',
        'users',
        id,
        newJson: jsonEncode(<String, Object?>{
          'username': normalized,
          'full_name': cleanName,
          'role': role.name,
        }),
      );
      AppLogger.info('users', 'User created userId=$id role=${role.name}');
      return AppUser(
        id: id,
        username: normalized,
        fullName: cleanName,
        role: role,
        mustChangePassword: false,
      );
    });
  }

  /// Enables or disables [userId]. Needs [Permission.manageUsers].
  Future<void> setActive(int userId, bool active) async {
    final AppUser actor = Session.requireUser();
    Session.requirePermission(Permission.manageUsers);

    await _db.transaction(() async {
      final UserRow? target = await _users.findById(userId);
      if (target == null) {
        throw const AppException('User not found.');
      }
      if (actor.role == Role.admin && target.role == Role.owner.name) {
        throw const AppException(
          'You are not allowed to do this.',
          key: 'errNotAllowed',
        );
      }
      if (!active && target.id == actor.id) {
        throw const AppException(
          'You cannot disable your own account.',
          key: 'errCannotDisableSelf',
        );
      }
      if (!active &&
          target.role == Role.admin.name &&
          target.isActive == 1 &&
          await _users.countActiveAdmins() <= 1) {
        throw const AppException(
          'The last active admin cannot be disabled.',
          key: 'errLastAdmin',
        );
      }

      await _users.updateActive(userId, isActive: active);
      await _audit.log(
        active ? 'user_enabled' : 'user_disabled',
        'users',
        userId,
        oldJson: jsonEncode(<String, Object?>{
          'is_active': target.isActive == 1,
        }),
        newJson: jsonEncode(<String, Object?>{'is_active': active}),
      );
      AppLogger.info(
        'users',
        'User active changed userId=$userId active=$active',
      );
    });
  }

  /// Resets password for [userId] and forces change at next login. Needs [Permission.manageUsers].
  Future<void> resetPassword(int userId, String newPassword) async {
    final AppUser actor = Session.requireUser();
    Session.requirePermission(Permission.manageUsers);
    validatePassword(newPassword);

    final UserRow? target = await _users.findById(userId);
    if (target == null) {
      throw const AppException('User not found.');
    }
    if (actor.role == Role.admin && target.role == Role.owner.name) {
      throw const AppException(
        'You are not allowed to do this.',
        key: 'errNotAllowed',
      );
    }

    final String hash = await _hasher.hash(newPassword);
    await _db.transaction(() async {
      await _users.updatePassword(userId, hash, mustChangePassword: true);
      await _audit.log('password_reset', 'users', userId);
    });
    AppLogger.info('users', 'Password reset userId=$userId');
  }
}

/// Provides [UserService].
final Provider<UserService> userServiceProvider = Provider<UserService>(
  (Ref ref) => UserService(
    ref.watch(appDatabaseProvider),
    ref.watch(userRepositoryProvider),
    ref.watch(passwordHasherProvider),
    ref.watch(auditServiceProvider),
  ),
);
