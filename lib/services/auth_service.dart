import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/errors/app_exception.dart';
import '../core/logging/app_logger.dart';
import '../core/session/app_user.dart';
import '../core/session/role.dart';
import '../core/session/session.dart';
import '../core/session/user_validation.dart';
import '../data/database.dart';
import '../data/providers.dart';
import '../data/repositories/user_repository.dart';
import 'audit_service.dart';
import 'password_hasher.dart';

class _LoginAttemptState {
  int failures = 0;
  DateTime? lockedUntil;
}

/// Handles authentication, lockout, password changes, first admin, and owner seed.
class AuthService {
  AuthService(
    this._db,
    this._users,
    this._hasher,
    this._audit, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  static const int maxFailedAttempts = 5;
  static const Duration lockoutDuration = Duration(seconds: 30);

  final AppDatabase _db;
  final UserRepository _users;
  final PasswordHasher _hasher;
  final AuditService _audit;
  final DateTime Function() _clock;
  final Map<String, _LoginAttemptState> _attempts =
      <String, _LoginAttemptState>{};

  /// Authenticates [username] and [password], updating [Session.current].
  Future<AppUser> login(String username, String password) async {
    final String normalized = username.trim().toLowerCase();
    final DateTime now = _clock();
    final _LoginAttemptState attempt = _attempts.putIfAbsent(
      normalized,
      _LoginAttemptState.new,
    );

    final DateTime? lockedUntil = attempt.lockedUntil;
    if (lockedUntil != null && now.isBefore(lockedUntil)) {
      final int remaining = lockedUntil.difference(now).inSeconds.clamp(1, 30);
      AppLogger.warn('auth', 'Locked login attempt for username=$normalized');
      throw AppException(
        'Too many failed login attempts. Try again in $remaining seconds.',
        key: 'errTooManyLogins',
        params: <String, String>{'seconds': '$remaining'},
      );
    }

    final UserRow? row = await _users.findByUsername(normalized);
    if (row == null) {
      _recordFailure(normalized, attempt, now);
      throw const AppException(
        'Invalid username or password.',
        key: 'errInvalidLogin',
      );
    }

    final bool passwordOk = await _hasher.verify(password, row.passwordHash);
    if (!passwordOk) {
      _recordFailure(normalized, attempt, now);
      throw const AppException(
        'Invalid username or password.',
        key: 'errInvalidLogin',
      );
    }

    if (row.isActive != 1) {
      AppLogger.warn('auth', 'Disabled login attempt for userId=${row.id}');
      throw const AppException(
        'This account is disabled.',
        key: 'errUserDisabled',
      );
    }

    _attempts.remove(normalized);
    final String nowIso = localIsoTimestamp(now);
    final AppUser appUser = userRowToAppUser(row).copyWith(lastLogin: nowIso);

    await _db.transaction(() async {
      await _users.updateLastLogin(row.id, nowIso);
      Session.current = appUser;
      await _audit.log('login', 'users', row.id);
    });

    AppLogger.info('auth', 'User logged in userId=${row.id}');
    return appUser;
  }

  /// Clears the active session.
  Future<void> logout() async {
    final AppUser? current = Session.current;
    if (current != null) {
      await _audit.log('logout', 'users', current.id);
      AppLogger.info('auth', 'User logged out userId=${current.id}');
    }
    Session.current = null;
  }

  /// Changes the currently signed-in user's password after verifying [oldPassword].
  Future<void> changePassword(String oldPassword, String newPassword) async {
    final AppUser current = Session.requireUser();
    validatePassword(newPassword);

    final UserRow? row = await _users.findById(current.id);
    if (row == null || !await _hasher.verify(oldPassword, row.passwordHash)) {
      throw const AppException(
        'Current password is incorrect.',
        key: 'errInvalidOldPassword',
      );
    }

    final String newHash = await _hasher.hash(newPassword);
    await _db.transaction(() async {
      await _users.updatePassword(
        current.id,
        newHash,
        mustChangePassword: false,
      );
      await _audit.log('password_changed', 'users', current.id);
    });

    Session.current = current.copyWith(mustChangePassword: false);
    AppLogger.info('auth', 'Password changed userId=${current.id}');
  }

  /// Returns `true` when at least one admin user exists.
  Future<bool> hasAnyAdmin() => _users.hasAnyAdmin();

  /// Creates the initial admin account on a fresh installation.
  Future<AppUser> createFirstAdmin(
    String username,
    String fullName,
    String password,
  ) async {
    final String normalized = validateAndNormalizeUsername(username);
    final String cleanName = validateFullName(fullName);
    validatePassword(password);

    final String hash = await _hasher.hash(password);
    final String nowIso = localIsoTimestamp(_clock());

    return _db.transaction(() async {
      if (await _users.hasAnyAdmin()) {
        throw const AppException(
          'You are not allowed to do this.',
          key: 'errNotAllowed',
        );
      }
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
        role: Role.admin,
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
          'role': Role.admin.name,
        }),
      );
      AppLogger.info('auth', 'First admin created userId=$id');
      return AppUser(
        id: id,
        username: normalized,
        fullName: cleanName,
        role: Role.admin,
        mustChangePassword: false,
      );
    });
  }

  /// Seeds the `owner` account once from compile-time [initialPassword].
  Future<void> ensureOwner(String? initialPassword) async {
    final UserRow? existing = await _users.findByUsername(Role.owner.name);
    if (existing != null) {
      return;
    }
    if (initialPassword == null || initialPassword.trim().isEmpty) {
      AppLogger.warn(
        'auth',
        'OWNER_INITIAL_PASSWORD is empty; owner account was not created',
      );
      return;
    }
    if (initialPassword.length < 6 || initialPassword.length > 64) {
      AppLogger.warn(
        'auth',
        'OWNER_INITIAL_PASSWORD has invalid length; owner account was not created',
      );
      return;
    }

    final String hash = await _hasher.hash(initialPassword);
    final String nowIso = localIsoTimestamp(_clock());

    await _db.transaction(() async {
      if (await _users.findByUsername(Role.owner.name) != null) {
        return;
      }
      final int id = await _users.insertUser(
        username: Role.owner.name,
        passwordHash: hash,
        fullName: 'Owner',
        role: Role.owner,
        mustChangePassword: true,
        createdAt: nowIso,
      );
      await _audit.log(
        'owner_seeded',
        'users',
        id,
        newJson: jsonEncode(<String, Object?>{
          'username': Role.owner.name,
          'role': Role.owner.name,
        }),
      );
      AppLogger.info('auth', 'Owner account seeded userId=$id');
    });
  }

  void _recordFailure(
    String normalizedUsername,
    _LoginAttemptState attempt,
    DateTime now,
  ) {
    attempt.failures += 1;
    if (attempt.failures >= maxFailedAttempts) {
      attempt.lockedUntil = now.add(lockoutDuration);
    }
    AppLogger.warn('auth', 'Failed login for username=$normalizedUsername');
  }
}

/// Provides [AuthService].
final Provider<AuthService> authServiceProvider = Provider<AuthService>(
  (Ref ref) => AuthService(
    ref.watch(appDatabaseProvider),
    ref.watch(userRepositoryProvider),
    ref.watch(passwordHasherProvider),
    ref.watch(auditServiceProvider),
  ),
);
