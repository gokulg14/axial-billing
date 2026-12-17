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

/// Reads, validates, audits, and streams application settings.
class SettingsService {
  SettingsService(this._db, this._repo, this._audit);

  final AppDatabase _db;
  final SettingsRepository _repo;
  final AuditService _audit;

  static final RegExp _prefixPattern = RegExp(r'^[A-Z0-9-]+$');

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
  };

  static const Set<String> _boolKeys = <String>{
    'prices_include_tax',
    'allow_negative_stock',
    'round_off',
    'purchase_by_user',
  };

  static const Set<String> _printerAndFolderKeys = <String>{
    'default_invoice_printer',
    'default_receipt_printer',
    'default_label_printer',
    'backup_folder',
  };

  static const Set<String> _positiveFloatKeys = <String>{
    'label_width_mm',
    'label_height_mm',
    'label_margin_top_mm',
    'label_margin_left_mm',
    'label_gap_x_mm',
    'label_gap_y_mm',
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
    final String normalized = _validateAndNormalize(key, value);
    await _persistSetting(key, normalized);
  }

  /// Updates the active UI `language` (`en` or `ml`) with audit logging. Any logged-in user.
  Future<void> setLanguage(String languageCode) async {
    Session.requireUser();
    final String normalized = _validateAndNormalize('language', languageCode);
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

  String _validateAndNormalize(String key, String raw) {
    final String trimmed = raw.trim();
    if (_boolKeys.contains(key)) {
      if (trimmed != '0' && trimmed != '1') {
        throw AppException(
          'Setting "$key" must be 0 or 1.',
          key: 'errInvalidSettingValue',
        );
      }
      return trimmed;
    }
    if (key == 'discount_mode') {
      if (trimmed != 'percent' && trimmed != 'amount') {
        throw const AppException(
          'discount_mode must be percent or amount.',
          key: 'errInvalidSettingValue',
        );
      }
      return trimmed;
    }
    if (key == 'language' || key == 'invoice_language') {
      if (trimmed != 'en' && trimmed != 'ml') {
        throw AppException(
          '$key must be en or ml.',
          key: 'errInvalidSettingValue',
        );
      }
      return trimmed;
    }
    if (key == 'receipt_width_mm') {
      if (trimmed != '58' && trimmed != '80') {
        throw const AppException(
          'receipt_width_mm must be 58 or 80.',
          key: 'errInvalidSettingValue',
        );
      }
      return trimmed;
    }
    if (key == 'sales_prefix' || key == 'purchase_prefix') {
      final String upper = trimmed.toUpperCase();
      if (upper.isEmpty ||
          upper.length > 10 ||
          !_prefixPattern.hasMatch(upper)) {
        throw const AppException(
          'Prefix must be 1 to 10 uppercase letters, digits, or hyphens.',
          key: 'errInvalidPrefix',
        );
      }
      return upper;
    }
    if (key == 'idle_lock_minutes') {
      final int? minutes = int.tryParse(trimmed);
      if (minutes == null || minutes < 0 || minutes > 240) {
        throw const AppException(
          'idle_lock_minutes must be between 0 and 240.',
          key: 'errInvalidSettingValue',
        );
      }
      return '$minutes';
    }
    if (_printerAndFolderKeys.contains(key)) {
      if (trimmed.length > 200) {
        throw AppException(
          '$key must be at most 200 characters.',
          key: 'errInvalidSettingValue',
        );
      }
      return trimmed;
    }
    if (key == 'support_name') {
      if (trimmed.length > 100) {
        throw const AppException(
          'support_name must be at most 100 characters.',
          key: 'errInvalidSettingValue',
        );
      }
      return trimmed;
    }
    if (key == 'support_phone') {
      if (trimmed.length > 20) {
        throw const AppException(
          'support_phone must be at most 20 characters.',
          key: 'errInvalidSettingValue',
        );
      }
      return trimmed;
    }
    if (key == 'print_after_save_type') {
      const Set<String> allowed = <String>{'a4', 'thermal', 'receipt', 'none'};
      if (!allowed.contains(trimmed)) {
        throw const AppException(
          'print_after_save_type must be a4, thermal, receipt, or none.',
          key: 'errInvalidSettingValue',
        );
      }
      return trimmed;
    }
    if (key == 'label_columns' || key == 'label_rows') {
      final int? count = int.tryParse(trimmed);
      if (count == null || count < 1 || count > 100) {
        throw AppException(
          '$key must be an integer between 1 and 100.',
          key: 'errInvalidSettingValue',
        );
      }
      return '$count';
    }
    if (_positiveFloatKeys.contains(key)) {
      final double? val = double.tryParse(trimmed);
      if (val == null || val.isNaN || val.isInfinite || val < 0 || val > 1000) {
        throw AppException(
          '$key must be a valid non-negative number.',
          key: 'errInvalidSettingValue',
        );
      }
      return trimmed;
    }
    throw AppException('Unknown setting key: $key', key: 'errUnknownSetting');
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
