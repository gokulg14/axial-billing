import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/errors/app_exception.dart';
import '../core/logging/app_logger.dart';
import '../core/session/permission.dart';
import '../core/session/session.dart';
import '../data/database.dart';
import '../data/providers.dart';
import '../data/repositories/tax_rate_repository.dart';
import 'audit_service.dart';

/// Formats [percentX100] cleanly without trailing decimal zeros (e.g. `1800` -> `18%`, `250` -> `2.5%`).
String formatTaxPercent(int percentX100) {
  final int whole = percentX100 ~/ 100;
  final int frac = percentX100 % 100;
  if (frac == 0) {
    return '$whole%';
  }
  final String fracStr = frac.toString().padLeft(2, '0');
  final String trimmedFrac = fracStr.endsWith('0')
      ? fracStr.substring(0, 1)
      : fracStr;
  return '$whole.$trimmedFrac%';
}

/// Builds the default display name for a GST rate (e.g. `1800` -> `GST 18%`).
String defaultTaxRateName(int percentX100) =>
    'GST ${formatTaxPercent(percentX100)}';

/// Parses a user-entered percent string (0..100, up to 2 decimals) into basis points (`percentX100`).
int parseTaxPercent(String input) {
  final String trimmed = input.trim();
  if (!RegExp(r'^\d+(?:\.\d{1,2})?$').hasMatch(trimmed)) {
    throw const AppException(
      'Enter a valid tax percentage between 0 and 100 (up to 2 decimals).',
      key: 'errInvalidSettingValue',
    );
  }
  final List<String> parts = trimmed.split('.');
  final int whole = int.parse(parts[0]);
  final int frac = parts.length == 2 ? int.parse(parts[1].padRight(2, '0')) : 0;
  final int x100 = whole * 100 + frac;
  if (x100 < 0 || x100 > 10000) {
    throw const AppException(
      'Tax percentage must be between 0 and 100.',
      key: 'errInvalidSettingValue',
    );
  }
  return x100;
}

/// Manages GST tax slabs (`0` to `100%` stored x100) with soft deactivation and audit logs.
class TaxRateService {
  TaxRateService(this._db, this._repo, this._audit);

  static const int maxPercentX100 = 10000;

  final AppDatabase _db;
  final TaxRateRepository _repo;
  final AuditService _audit;

  /// Lists tax rates (`activeOnly: true` by default). No special permission required.
  Future<List<TaxRateRow>> list({bool activeOnly = true}) =>
      _repo.list(activeOnly: activeOnly);

  /// Streams tax rates reactively. No special permission required.
  Stream<List<TaxRateRow>> watchAll({bool activeOnly = false}) =>
      _repo.watchAll(activeOnly: activeOnly);

  /// Adds an active tax rate. Defaults [name] to `GST <percent>%` if blank. Needs [Permission.editSettings].
  Future<TaxRateRow> add(String name, int percentX100) async {
    Session.requirePermission(Permission.editSettings);
    _validatePercent(percentX100);
    final String resolvedName = _resolveName(name, percentX100);

    final TaxRateRow created = await _db.transaction(() async {
      final TaxRateRow? duplicate = await _repo.findActiveByPercent(
        percentX100,
      );
      if (duplicate != null) {
        throw const AppException(
          'An active tax rate with this percentage already exists.',
          key: 'errDuplicateTaxRate',
        );
      }
      final TaxRateRow row = await _repo.insert(resolvedName, percentX100);
      await _audit.log(
        'tax_rate_created',
        'tax_rates',
        row.id,
        newJson: jsonEncode(_rateJson(row)),
      );
      return row;
    });

    AppLogger.info('tax', 'Tax rate added id=${created.id}');
    return created;
  }

  /// Updates an existing tax rate's name and percentage. Needs [Permission.editSettings].
  Future<void> update(int id, String name, int percentX100) async {
    Session.requirePermission(Permission.editSettings);
    _validatePercent(percentX100);
    final String resolvedName = _resolveName(name, percentX100);

    await _db.transaction(() async {
      final TaxRateRow? existing = await _repo.findById(id);
      if (existing == null) {
        throw const AppException(
          'Tax rate not found.',
          key: 'errInvalidSettingValue',
        );
      }
      if (existing.isActive == 1) {
        final TaxRateRow? duplicate = await _repo.findActiveByPercent(
          percentX100,
          excludeId: id,
        );
        if (duplicate != null) {
          throw const AppException(
            'An active tax rate with this percentage already exists.',
            key: 'errDuplicateTaxRate',
          );
        }
      }
      await _repo.updateRate(id, resolvedName, percentX100);
      await _audit.log(
        'tax_rate_updated',
        'tax_rates',
        id,
        oldJson: jsonEncode(_rateJson(existing)),
        newJson: jsonEncode(<String, Object?>{
          'name': resolvedName,
          'percent_x100': percentX100,
          'is_active': existing.isActive,
        }),
      );
    });

    AppLogger.info('tax', 'Tax rate updated id=$id');
  }

  /// Enables or disables a tax rate, blocking disabling the last active rate. Needs [Permission.editSettings].
  Future<void> setActive(int id, bool active) async {
    Session.requirePermission(Permission.editSettings);

    await _db.transaction(() async {
      final TaxRateRow? existing = await _repo.findById(id);
      if (existing == null) {
        throw const AppException(
          'Tax rate not found.',
          key: 'errInvalidSettingValue',
        );
      }
      final bool wasActive = existing.isActive == 1;
      if (wasActive == active) {
        return;
      }

      if (!active) {
        if (await _repo.countActive() <= 1) {
          throw const AppException(
            'The last active tax rate cannot be disabled.',
            key: 'errLastTaxRate',
          );
        }
      } else {
        final TaxRateRow? duplicate = await _repo.findActiveByPercent(
          existing.percentX100,
          excludeId: id,
        );
        if (duplicate != null) {
          throw const AppException(
            'An active tax rate with this percentage already exists.',
            key: 'errDuplicateTaxRate',
          );
        }
      }

      await _repo.setActive(id, active);
      await _audit.log(
        active ? 'tax_rate_enabled' : 'tax_rate_disabled',
        'tax_rates',
        id,
        oldJson: jsonEncode(<String, Object?>{'is_active': existing.isActive}),
        newJson: jsonEncode(<String, Object?>{'is_active': active ? 1 : 0}),
      );
    });

    AppLogger.info('tax', 'Tax rate active=$active id=$id');
  }

  void _validatePercent(int percentX100) {
    if (percentX100 < 0 || percentX100 > maxPercentX100) {
      throw const AppException(
        'Tax percentage must be between 0 and 100.',
        key: 'errInvalidSettingValue',
      );
    }
  }

  String _resolveName(String rawName, int percentX100) {
    final String trimmed = rawName.trim();
    if (trimmed.isEmpty) {
      return defaultTaxRateName(percentX100);
    }
    if (trimmed.length > 100) {
      throw const AppException(
        'Tax rate name must be at most 100 characters.',
        key: 'errNameTooLong',
      );
    }
    return trimmed;
  }

  static Map<String, Object?> _rateJson(TaxRateRow row) => <String, Object?>{
    'name': row.name,
    'percent_x100': row.percentX100,
    'is_active': row.isActive,
  };
}

/// Provides the application [TaxRateService].
final Provider<TaxRateService> taxRateServiceProvider =
    Provider<TaxRateService>(
      (Ref ref) => TaxRateService(
        ref.watch(appDatabaseProvider),
        ref.watch(taxRateRepositoryProvider),
        ref.watch(auditServiceProvider),
      ),
    );

/// Streams all tax rates (active and inactive) for management screens.
final StreamProvider<List<TaxRateRow>> allTaxRatesProvider =
    StreamProvider<List<TaxRateRow>>(
      (Ref ref) =>
          ref.watch(taxRateServiceProvider).watchAll(activeOnly: false),
    );
