import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/errors/app_exception.dart';
import '../core/logging/app_logger.dart';
import '../core/session/permission.dart';
import '../core/session/session.dart';
import '../data/database.dart';
import '../data/providers.dart';
import '../data/repositories/settings_repository.dart';
import 'audit_service.dart';
import 'settings_validation.dart';

/// Reads, validates, audits, and streams application settings.
class SettingsService {
  SettingsService(this._db, this._repo, this._audit);

  final AppDatabase _db;
  final SettingsRepository _repo;
  final AuditService _audit;

  static const Set<String> _allowedKeys = <String>{
    'prices_include_tax',
    'allow_negative_stock',
    'discount_mode',
    'round_off',
    'purchase_by_user',
    'language',
    'idle_lock_minutes',
    'receipt_width_mm',
    'sales_prefix',
    'purchase_prefix',
    'default_invoice_printer',
    'default_receipt_printer',
    'default_label_printer',
    'backup_folder',
    'invoice_language',
    'print_after_save_type',
    'label_columns',
    'label_rows',
    'label_width_mm',
    'label_height_mm',
    'label_margin_top_mm',
    'label_margin_left_mm',
    'label_gap_x_mm',
    'label_gap_y_mm',
    'support_name',
    'support_phone',
    'demo_safety_path',
  };

  /// Returns whether [key] is part of the seeded settings whitelist.
  static bool isKnownKey(String key) => _allowedKeys.contains(key);

  /// Reads the stored string for [key]. No special permission required.
  Future<String> getString(String key) async {
    _requireKnownKey(key);
    return (await _repo.getValue(key)) ?? '';
  }

  /// Reads a `'0'`/`'1'` setting as a boolean (`value == '1'`).
  Future<bool> getBool(String key) async => (await getString(key)) == '1';

  /// Reads an integer setting, throwing [AppException] (`errInvalidSettingValue`) if non-numeric.
  Future<int> getInt(String key) async {
    final String raw = (await getString(key)).trim();
    final int? parsed = int.tryParse(raw);
    if (parsed == null) {
      throw AppException(
        'Setting "$key" does not contain a valid integer.',
        key: 'errInvalidSettingValue',
      );
    }
    return parsed;
  }

  /// Streams all settings as a key-value map.
  Stream<Map<String, String>> watchAll() => _repo.watchAll();

  /// Validates and updates [key] to [value] with audit logging. Needs [Permission.editSettings].
  Future<void> set(String key, String value) async {
    Session.requirePermission(Permission.editSettings);
    _requireKnownKey(key);
    final String normalized = validateAndNormalizeSetting(key, value);
    await _persistSetting(key, normalized);
  }

  /// Updates the active UI `language` (`en` or `ml`) with audit logging. Any logged-in user.
  Future<void> setLanguage(String languageCode) async {
    Session.requireUser();
    final String normalized = validateAndNormalizeSetting(
      'language',
      languageCode,
    );
    await _persistSetting('language', normalized);
  }

  Future<void> _persistSetting(String key, String normalized) async {
    await _db.transaction(() async {
      final SettingRow? existing = await _repo.getRow(key);
      final String? oldValue = existing?.value;
      final int rowId = await _repo.upsert(key, normalized);
      await _audit.log(
        'setting_updated',
        'settings',
        rowId,
        oldJson: jsonEncode(<String, Object?>{'key': key, 'value': oldValue}),
        newJson: jsonEncode(<String, Object?>{'key': key, 'value': normalized}),
      );
    });
    AppLogger.info('settings', 'Updated setting key=$key');
  }

  void _requireKnownKey(String key) {
    if (!isKnownKey(key)) {
      throw AppException('Unknown setting key: $key', key: 'errUnknownSetting');
    }
  }
}

/// Provides the application [SettingsService].
final Provider<SettingsService> settingsServiceProvider =
    Provider<SettingsService>(
      (Ref ref) => SettingsService(
        ref.watch(appDatabaseProvider),
        ref.watch(settingsRepositoryProvider),
        ref.watch(auditServiceProvider),
      ),
    );

/// Streams all stored settings reactively.
final StreamProvider<Map<String, String>> allSettingsProvider =
    StreamProvider<Map<String, String>>(
      (Ref ref) => ref.watch(settingsServiceProvider).watchAll(),
    );
