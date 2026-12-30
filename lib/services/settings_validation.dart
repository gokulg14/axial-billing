import '../core/errors/app_exception.dart';

final RegExp _prefixPattern = RegExp(r'^[A-Z0-9-]+$');
final RegExp _oneDecimalPattern = RegExp(r'^\d+(?:\.\d)?$');

const Set<String> _boolSettingKeys = <String>{
  'prices_include_tax',
  'allow_negative_stock',
  'round_off',
  'purchase_by_user',
};

const Set<String> _printerAndFolderKeys = <String>{
  'default_invoice_printer',
  'default_receipt_printer',
  'default_label_printer',
  'backup_folder',
};

const Set<String> _labelZeroToFiftyKeys = <String>{
  'label_margin_top_mm',
  'label_margin_left_mm',
  'label_gap_x_mm',
  'label_gap_y_mm',
};

/// Validates and normalizes [raw] value for whitelisted setting [key].
String validateAndNormalizeSetting(String key, String raw) {
  final String trimmed = raw.trim();
  if (_boolSettingKeys.contains(key)) {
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
  if (key == 'print_after_save_type') {
    if (trimmed != 'a4' && trimmed != 'receipt') {
      throw const AppException(
        'print_after_save_type must be a4 or receipt.',
        key: 'errInvalidSettingValue',
      );
    }
    return trimmed;
  }
  if (key == 'sales_prefix' || key == 'purchase_prefix') {
    final String upper = trimmed.toUpperCase();
    if (upper.isEmpty || upper.length > 10 || !_prefixPattern.hasMatch(upper)) {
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
  if (key == 'demo_safety_path') {
    if (trimmed.length > 500) {
      throw const AppException(
        'demo_safety_path must be at most 500 characters.',
        key: 'errInvalidSettingValue',
      );
    }
    return trimmed;
  }
  if (key == 'label_columns') {
    return _validateIntRange(key, trimmed, 1, 10);
  }
  if (key == 'label_rows') {
    return _validateIntRange(key, trimmed, 1, 20);
  }
  if (key == 'label_width_mm') {
    return _validateDecimalMm(key, trimmed, 20, 210);
  }
  if (key == 'label_height_mm') {
    return _validateDecimalMm(key, trimmed, 10, 297);
  }
  if (_labelZeroToFiftyKeys.contains(key)) {
    return _validateDecimalMm(key, trimmed, 0, 50);
  }
  throw AppException('Unknown setting key: $key', key: 'errUnknownSetting');
}

String _validateIntRange(String key, String trimmed, int min, int max) {
  final int? parsed = int.tryParse(trimmed);
  if (parsed == null || parsed < min || parsed > max) {
    throw AppException(
      '$key must be an integer between $min and $max.',
      key: 'errInvalidLabelSetting',
    );
  }
  return '$parsed';
}

String _validateDecimalMm(String key, String trimmed, double min, double max) {
  if (!_oneDecimalPattern.hasMatch(trimmed)) {
    throw AppException(
      '$key must be a number with at most one decimal place.',
      key: 'errInvalidLabelSetting',
    );
  }
  final double? parsed = double.tryParse(trimmed);
  if (parsed == null ||
      parsed.isNaN ||
      parsed.isInfinite ||
      parsed < min ||
      parsed > max) {
    throw AppException(
      '$key must be between $min and $max mm.',
      key: 'errInvalidLabelSetting',
    );
  }
  return trimmed;
}
