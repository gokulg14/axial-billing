import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database.dart';
import '../providers.dart';

/// Persistence layer for key-value configuration rows in `settings`.
class SettingsRepository {
  SettingsRepository(this._db);

  final AppDatabase _db;

  /// Returns the [SettingRow] for [key], or `null` if missing.
  Future<SettingRow?> getRow(String key) {
    return (_db.select(
      _db.settings,
    )..where(($SettingsTable s) => s.key.equals(key))).getSingleOrNull();
  }

  /// Returns the string value for [key], or `null` if missing.
  Future<String?> getValue(String key) async {
    final SettingRow? row = await getRow(key);
    return row?.value;
  }

  /// Returns all settings keyed by `key`.
  Future<Map<String, String>> getAll() async {
    final List<SettingRow> rows = await _db.select(_db.settings).get();
    return <String, String>{
      for (final SettingRow row in rows) row.key: row.value,
    };
  }

  /// Streams all settings keyed by `key`.
  Stream<Map<String, String>> watchAll() {
    return _db
        .select(_db.settings)
        .watch()
        .map(
          (List<SettingRow> rows) => <String, String>{
            for (final SettingRow row in rows) row.key: row.value,
          },
        );
  }

  /// Inserts or updates [key] with [value] and returns the row id.
  Future<int> upsert(String key, String value) async {
    final SettingRow? existing = await getRow(key);
    if (existing == null) {
      return _db
          .into(_db.settings)
          .insert(SettingsCompanion.insert(key: key, value: value));
    }
    await (_db.update(_db.settings)
          ..where(($SettingsTable s) => s.id.equals(existing.id)))
        .write(SettingsCompanion(value: Value<String>(value)));
    return existing.id;
  }
}

/// Provides the application [SettingsRepository].
final Provider<SettingsRepository> settingsRepositoryProvider =
    Provider<SettingsRepository>(
      (Ref ref) => SettingsRepository(ref.watch(appDatabaseProvider)),
    );
