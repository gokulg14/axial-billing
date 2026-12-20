import '../../data/database.dart';
import '../errors/app_exception.dart';
import 'item_models.dart';
import 'units.dart';

/// Validated normalized item input fields.
class ValidatedItem {
  const ValidatedItem({
    required this.name,
    required this.code,
    required this.explicitBarcode,
    required this.hsn,
    required this.unit,
    required this.openingStockMilli,
    required this.reorderLevelMilli,
  });

  final String name;
  final String? code;
  final String? explicitBarcode;
  final String hsn;
  final String unit;
  final int openingStockMilli;
  final int reorderLevelMilli;
}

/// Validates and normalizes all fields of [input] against tax rate [percentX100].
ValidatedItem validateItemInput(ItemInput input, int percentX100) {
  final String name = validateItemName(input.name);
  final String? code = validateItemCode(input.code);
  final String unit = validateItemUnit(input.unit);
  validateItemPrices(input.purchasePrice, input.sellingPrice, input.mrp);
  final int openingMilli = validateItemQtyMilli(
    input.openingStockMilli,
    allowZero: true,
  );
  final int reorderMilli = validateItemQtyMilli(
    input.reorderLevelMilli,
    allowZero: true,
  );
  final String hsn = validateItemHsn(input.hsn, percentX100);
  final String? explicitBarcode = validateOptionalBarcode(input.barcode);
  return ValidatedItem(
    name: name,
    code: code,
    explicitBarcode: explicitBarcode,
    hsn: hsn,
    unit: unit,
    openingStockMilli: openingMilli,
    reorderLevelMilli: reorderMilli,
  );
}

/// Maximum allowed money value (10,000,000,000 paise = ₹10,00,00,000.00).
const int kMaxItemPricePaise = 10000000000;

/// Maximum allowed quantity in thousandths (9,999,999.999).
const int kMaxItemQtyMilli = 9999999999;

final RegExp _hsnPattern = RegExp(r'^(?:\d{4}|\d{6}|\d{8})$');
final RegExp _printableAscii = RegExp(r'^[\x20-\x7E]+$');

/// Validates item name (1..100 trimmed characters).
String validateItemName(String raw) {
  final String name = raw.trim();
  if (name.isEmpty) {
    throw const AppException(
      'Item name is required.',
      key: 'errRequired',
      params: <String, String>{'field': 'Name'},
    );
  }
  if (name.length > 100) {
    throw const AppException(
      'Name must be at most 100 characters.',
      key: 'errNameTooLong',
    );
  }
  return name;
}

/// Validates optional item code (up to 30 trimmed characters).
String? validateItemCode(String? raw) {
  if (raw == null) {
    return null;
  }
  final String trimmed = raw.trim();
  if (trimmed.isEmpty) {
    return null;
  }
  if (trimmed.length > 30) {
    throw const AppException(
      'Item code must be at most 30 characters.',
      key: 'errInvalidItemCode',
    );
  }
  return trimmed;
}

/// Validates optional scanner barcode (1..40 printable ASCII characters).
String? validateOptionalBarcode(String? raw) {
  if (raw == null) {
    return null;
  }
  final String trimmed = raw.trim();
  if (trimmed.isEmpty) {
    return null;
  }
  if (trimmed.length > 40 || !_printableAscii.hasMatch(trimmed)) {
    throw const AppException(
      'Barcode must be 1 to 40 characters.',
      key: 'errBarcodeTooLong',
    );
  }
  return trimmed;
}

/// Validates HSN (4, 6, or 8 digits; optional only when [percentX100] is `0`).
String validateItemHsn(String raw, int percentX100) {
  final String hsn = raw.trim();
  if (hsn.isEmpty) {
    if (percentX100 > 0) {
      throw const AppException(
        'HSN must have 4, 6 or 8 digits.',
        key: 'errInvalidHsn',
      );
    }
    return '';
  }
  if (!_hsnPattern.hasMatch(hsn)) {
    throw const AppException(
      'HSN must have 4, 6 or 8 digits.',
      key: 'errInvalidHsn',
    );
  }
  return hsn;
}

/// Validates unit against [kUnits].
String validateItemUnit(String raw) {
  final String unit = raw.trim();
  if (!kUnits.contains(unit)) {
    throw const AppException('Select a valid unit.', key: 'errInvalidUnit');
  }
  return unit;
}

/// Validates purchase, selling, and MRP prices (`0..10000000000` paise).
void validateItemPrices(int purchasePrice, int sellingPrice, int mrp) {
  for (final int price in <int>[purchasePrice, sellingPrice, mrp]) {
    if (price < 0) {
      throw const AppException(
        'Price cannot be negative.',
        key: 'errPriceNegative',
      );
    }
    if (price > kMaxItemPricePaise) {
      throw const AppException(
        'Price cannot exceed 1,00,00,000.00.',
        key: 'errPriceTooHigh',
      );
    }
  }
}

/// Validates a quantity in milli-units (`0` or positive up to [kMaxItemQtyMilli]).
int validateItemQtyMilli(int qtyMilli, {required bool allowZero}) {
  if (qtyMilli < 0 || (!allowZero && qtyMilli == 0)) {
    throw const AppException(
      'Quantity must be zero or more.',
      key: 'errQtyZero',
    );
  }
  if (qtyMilli > kMaxItemQtyMilli) {
    throw const AppException(
      'Quantity cannot exceed 9,999,999.999.',
      key: 'errQtyTooHigh',
    );
  }
  return qtyMilli;
}

/// Validates a required non-empty note.
String validateRequiredNote(String note) {
  final String trimmed = note.trim();
  if (trimmed.isEmpty) {
    throw const AppException('A note is required.', key: 'errNoteRequired');
  }
  return trimmed;
}

/// Serializes audited fields of an [ItemRow].
Map<String, Object?> itemAuditMap(ItemRow row) => <String, Object?>{
  'name': row.name,
  'code': row.code,
  'barcode': row.barcode,
  'hsn': row.hsn,
  'unit': row.unit,
  'purchase_price': row.purchasePrice,
  'selling_price': row.sellingPrice,
  'mrp': row.mrp,
  'tax_rate_id': row.taxRateId,
  'reorder_level_milli': row.reorderLevelMilli,
};
