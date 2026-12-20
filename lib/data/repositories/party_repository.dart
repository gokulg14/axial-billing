import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database.dart';
import '../providers.dart';

/// Persistence layer for `parties` (customers and suppliers).
class PartyRepository {
  PartyRepository(this._db);

  final AppDatabase _db;

  /// Finds a party by [id], or `null` if missing.
  Future<PartyRow?> findById(int id) {
    return (_db.select(
      _db.parties,
    )..where(($PartiesTable p) => p.id.equals(id))).getSingleOrNull();
  }

  /// Returns the seeded Walk-in Customer row (`is_walkin = 1`).
  Future<PartyRow?> findWalkIn() {
    return (_db.select(
      _db.parties,
    )..where(($PartiesTable p) => p.isWalkin.equals(1))).getSingleOrNull();
  }

  /// Inserts a party row and returns the created record.
  Future<PartyRow> insert(PartiesCompanion companion) async {
    final int id = await _db.into(_db.parties).insert(companion);
    return (await findById(id))!;
  }

  /// Updates editable fields for [id] (`is_walkin` untouched).
  Future<PartyRow> updateFields(
    int id, {
    required String type,
    required String name,
    required String phone,
    required String address,
    required String stateCode,
    required String gstin,
  }) async {
    await (_db.update(
      _db.parties,
    )..where(($PartiesTable p) => p.id.equals(id))).write(
      PartiesCompanion(
        type: Value<String>(type),
        name: Value<String>(name),
        phone: Value<String>(phone),
        address: Value<String>(address),
        stateCode: Value<String>(stateCode),
        gstin: Value<String>(gstin),
      ),
    );
    return (await findById(id))!;
  }

  /// Sets [id]'s active status.
  Future<void> setActive(int id, bool active) {
    return (_db.update(_db.parties)
          ..where(($PartiesTable p) => p.id.equals(id)))
        .write(PartiesCompanion(isActive: Value<int>(active ? 1 : 0)));
  }

  /// Finds active parties matching [phone] (exact trimmed or normalized digit match).
  Future<List<PartyRow>> findActiveByPhone(String phone) {
    return (_db.select(_db.parties)..where(
          ($PartiesTable p) => p.isActive.equals(1) & p.phone.equals(phone),
        ))
        .get();
  }

  /// Returns all active parties for normalized phone matching.
  Future<List<PartyRow>> listActiveWithPhone() {
    return (_db.select(_db.parties)..where(
          ($PartiesTable p) => p.isActive.equals(1) & p.phone.equals('').not(),
        ))
        .get();
  }

  /// Searches parties by name or phone (contains, LIKE-escaped), filtered by [type] and [activeOnly].
  Future<List<PartyRow>> search(
    String text, {
    String? type,
    bool activeOnly = true,
  }) async {
    final List<String> conditions = <String>[];
    final List<Variable<Object>> vars = <Variable<Object>>[];

    if (activeOnly) {
      conditions.add('is_active = 1');
    }
    if (type != null && type.isNotEmpty) {
      if (type == 'customer' || type == 'supplier') {
        conditions.add('(type = ? OR type = ?)');
        vars.add(Variable<String>(type));
        vars.add(const Variable<String>('both'));
      } else {
        conditions.add('type = ?');
        vars.add(Variable<String>(type));
      }
    }

    final String trimmed = text.trim();
    if (trimmed.isNotEmpty) {
      final String escapedLower = _escapeLike(trimmed.toLowerCase());
      final String pattern = '%$escapedLower%';
      conditions.add(
        r"(LOWER(name) LIKE ? ESCAPE '\' OR LOWER(phone) LIKE ? ESCAPE '\')",
      );
      vars.add(Variable<String>(pattern));
      vars.add(Variable<String>(pattern));
    }

    final String whereClause = conditions.isEmpty
        ? ''
        : ' WHERE ${conditions.join(' AND ')}';
    final List<QueryRow> rows = await _db
        .customSelect(
          'SELECT * FROM parties$whereClause ORDER BY is_walkin DESC, LOWER(name), name',
          variables: vars,
          readsFrom: <ResultSetImplementation<dynamic, dynamic>>{_db.parties},
        )
        .get();
    return rows.map((QueryRow r) => _db.parties.map(r.data)).toList();
  }

  static String _escapeLike(String input) {
    return input
        .replaceAll(r'\', r'\\')
        .replaceAll('%', r'\%')
        .replaceAll('_', r'\_');
  }
}

/// Provides the application [PartyRepository].
final Provider<PartyRepository> partyRepositoryProvider =
    Provider<PartyRepository>(
      (Ref ref) => PartyRepository(ref.watch(appDatabaseProvider)),
    );
