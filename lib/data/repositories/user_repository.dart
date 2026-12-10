import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/session/app_user.dart';
import '../../core/session/role.dart';
import '../database.dart';
import '../providers.dart';

/// Maps a Drift [UserRow] to the domain [AppUser].
AppUser userRowToAppUser(UserRow row) {
  return AppUser(
    id: row.id,
    username: row.username,
    fullName: row.fullName,
    role: Role.fromName(row.role),
    mustChangePassword: row.mustChangePassword == 1,
    isActive: row.isActive == 1,
    lastLogin: row.lastLogin,
  );
}

/// Drift repository for user account queries and mutations.
class UserRepository {
  const UserRepository(this._db);

  final AppDatabase _db;

  /// Finds a user by lower-cased [username].
  Future<UserRow?> findByUsername(String username) {
    return (_db.select(
      _db.users,
    )..where(($UsersTable u) => u.username.equals(username))).getSingleOrNull();
  }

  /// Finds a user by primary key [id].
  Future<UserRow?> findById(int id) {
    return (_db.select(
      _db.users,
    )..where(($UsersTable u) => u.id.equals(id))).getSingleOrNull();
  }

  /// Lists users, optionally including `owner` accounts.
  Future<List<UserRow>> listAll({bool includeOwners = false}) async {
    final SimpleSelectStatement<$UsersTable, UserRow> query = _db.select(
      _db.users,
    );
    if (!includeOwners) {
      query.where(($UsersTable u) => u.role.equals(Role.owner.name).not());
    }
    final List<UserRow> rows = await query.get();
    rows.sort(
      (UserRow a, UserRow b) =>
          a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase()),
    );
    return rows;
  }

  /// Returns `true` if at least one `admin` account exists.
  Future<bool> hasAnyAdmin() async {
    final List<UserRow> rows = await (_db.select(
      _db.users,
    )..where(($UsersTable u) => u.role.equals(Role.admin.name))).get();
    return rows.isNotEmpty;
  }

  /// Counts active `admin` accounts.
  Future<int> countActiveAdmins() async {
    final List<UserRow> rows =
        await (_db.select(_db.users)..where(
              ($UsersTable u) =>
                  u.role.equals(Role.admin.name) & u.isActive.equals(1),
            ))
            .get();
    return rows.length;
  }

  /// Inserts a new user row and returns its generated ID.
  Future<int> insertUser({
    required String username,
    required String passwordHash,
    required String fullName,
    required Role role,
    required bool mustChangePassword,
    required String createdAt,
  }) {
    return _db
        .into(_db.users)
        .insert(
          UsersCompanion.insert(
            username: username,
            passwordHash: passwordHash,
            fullName: fullName,
            role: role.name,
            mustChangePassword: Value<int>(mustChangePassword ? 1 : 0),
            createdAt: createdAt,
          ),
        );
  }

  /// Updates `last_login` for [id].
  Future<void> updateLastLogin(int id, String timestamp) {
    return (_db.update(_db.users)..where(($UsersTable u) => u.id.equals(id)))
        .write(UsersCompanion(lastLogin: Value<String?>(timestamp)));
  }

  /// Updates password hash and forced-change flag for [id].
  Future<void> updatePassword(
    int id,
    String passwordHash, {
    required bool mustChangePassword,
  }) {
    return (_db.update(
      _db.users,
    )..where(($UsersTable u) => u.id.equals(id))).write(
      UsersCompanion(
        passwordHash: Value<String>(passwordHash),
        mustChangePassword: Value<int>(mustChangePassword ? 1 : 0),
      ),
    );
  }

  /// Updates `is_active` for [id].
  Future<void> updateActive(int id, {required bool isActive}) {
    return (_db.update(_db.users)..where(($UsersTable u) => u.id.equals(id)))
        .write(UsersCompanion(isActive: Value<int>(isActive ? 1 : 0)));
  }
}

/// Provides [UserRepository].
final Provider<UserRepository> userRepositoryProvider =
    Provider<UserRepository>(
      (Ref ref) => UserRepository(ref.watch(appDatabaseProvider)),
    );
