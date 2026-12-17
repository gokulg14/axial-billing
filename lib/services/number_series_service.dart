import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/dates.dart';
import '../data/database.dart';
import '../data/providers.dart';
import '../data/repositories/number_series_repository.dart';
import '../data/repositories/settings_repository.dart';

/// Allocates and previews financial-year document numbers (`PREFIX/FY/NNNN`).
class NumberSeriesService {
  NumberSeriesService(this._db, this._seriesRepo, this._settingsRepo);

  final AppDatabase _db;
  final NumberSeriesRepository _seriesRepo;
  final SettingsRepository _settingsRepo;

  /// Atomically allocates the next number for [docType] (`sales` or `purchase`)
  /// in the financial year of [date]. Runs inside a transaction/savepoint so a
  /// rolled-back caller transaction never consumes a number.
  Future<String> next(String docType, DateTime date) {
    final String normalizedType = _validateDocType(docType);
    return _db.transaction(() async {
      final String fy = financialYearLabel(date);
      final String prefix = await _currentPrefix(normalizedType);
      final NumberSeriesRow? existing = await _seriesRepo.findSeries(
        normalizedType,
        fy,
      );

      final int issuedNo;
      if (existing == null) {
        issuedNo = 1;
        await _seriesRepo.insertSeries(
          docType: normalizedType,
          prefix: prefix,
          fyLabel: fy,
          nextNo: 2,
        );
      } else {
        issuedNo = existing.nextNo;
        await _seriesRepo.updateSeries(
          existing.id,
          prefix: prefix,
          nextNo: issuedNo + 1,
        );
      }
      return _formatNumber(prefix, fy, issuedNo);
    });
  }

  /// Returns the next document number for [docType] and [date] without modifying state.
  Future<String> peek(String docType, DateTime date) async {
    final String normalizedType = _validateDocType(docType);
    final String fy = financialYearLabel(date);
    final String prefix = await _currentPrefix(normalizedType);
    final NumberSeriesRow? existing = await _seriesRepo.findSeries(
      normalizedType,
      fy,
    );
    final int nextNo = existing?.nextNo ?? 1;
    return _formatNumber(prefix, fy, nextNo);
  }

  Future<String> _currentPrefix(String docType) async {
    final String key = docType == 'sales' ? 'sales_prefix' : 'purchase_prefix';
    final String fallback = docType == 'sales' ? 'INV' : 'PUR';
    final String? stored = await _settingsRepo.getValue(key);
    final String trimmed = stored?.trim().toUpperCase() ?? '';
    return trimmed.isEmpty ? fallback : trimmed;
  }

  static String _validateDocType(String docType) {
    if (docType != 'sales' && docType != 'purchase') {
      throw ArgumentError.value(
        docType,
        'docType',
        'Expected sales or purchase',
      );
    }
    return docType;
  }

  static String _formatNumber(String prefix, String fy, int number) {
    final String padded = number.toString().padLeft(4, '0');
    return '$prefix/$fy/$padded';
  }
}

/// Provides the application [NumberSeriesService].
final Provider<NumberSeriesService> numberSeriesServiceProvider =
    Provider<NumberSeriesService>(
      (Ref ref) => NumberSeriesService(
        ref.watch(appDatabaseProvider),
        ref.watch(numberSeriesRepositoryProvider),
        ref.watch(settingsRepositoryProvider),
      ),
    );
