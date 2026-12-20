import '../../data/database.dart';
import '../errors/app_exception.dart';
import '../india/gstin.dart';
import '../india/states.dart';

/// Allowed values for `parties.type`.
const Set<String> kAllowedPartyTypes = <String>{'customer', 'supplier', 'both'};

/// Validates party `type` (`customer`, `supplier`, or `both`).
String validatePartyType(String raw) {
  final String type = raw.trim().toLowerCase();
  if (!kAllowedPartyTypes.contains(type)) {
    throw const AppException(
      'Party type must be customer, supplier, or both.',
      key: 'errInvalidSettingValue',
    );
  }
  return type;
}

/// Validates party `name` (1..100 trimmed characters).
String validatePartyName(String raw) {
  final String name = raw.trim();
  if (name.isEmpty) {
    throw const AppException(
      'Party name is required.',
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

/// Extracts digits from [raw] after removing spaces, plus signs, and dashes.
String stripPhoneSeparators(String raw) =>
    raw.trim().replaceAll(RegExp(r'[\s+-]'), '');

/// Normalizes Indian local prefixes (`+91`/`0`) for duplicate-phone matching.
String canonicalPhoneKey(String raw) {
  final String digits = stripPhoneSeparators(raw);
  if (digits.length == 12 && digits.startsWith('91')) {
    return digits.substring(2);
  }
  if (digits.length == 11 && digits.startsWith('0')) {
    return digits.substring(1);
  }
  return digits;
}

/// Validates optional phone (if non-empty, 10..15 digits after removing spaces, `+`, `-`).
String validatePartyPhone(String raw) {
  final String phone = raw.trim();
  if (phone.isEmpty) {
    return '';
  }
  final String digits = stripPhoneSeparators(phone);
  if (digits.length < 10 ||
      digits.length > 15 ||
      !RegExp(r'^[0-9]+$').hasMatch(digits)) {
    throw const AppException(
      'Phone must have 10 to 15 digits.',
      key: 'errInvalidPhone',
    );
  }
  return phone;
}

/// Validates optional address (up to 500 trimmed characters).
String validatePartyAddress(String raw) {
  final String addr = raw.trim();
  if (addr.length > 500) {
    throw const AppException(
      'Address must be at most 500 characters.',
      key: 'errTextTooLong',
      params: <String, String>{'field': 'Address'},
    );
  }
  return addr;
}

/// Validates optional GSTIN against [stateCode] (requires a valid state if non-empty).
String validatePartyGstin(String raw, String stateCode) {
  final String gstin = normalizeGstin(raw);
  if (gstin.isEmpty) {
    return '';
  }
  if (stateCode.isEmpty ||
      !kIndianStates.containsKey(stateCode) ||
      !isValidGstin(gstin, stateCode)) {
    throw const AppException(
      'GSTIN is not valid for the selected state.',
      key: 'errInvalidGstin',
    );
  }
  return gstin;
}

/// Serializes audited fields of a [PartyRow].
Map<String, Object?> partyAuditMap(PartyRow row) => <String, Object?>{
  'type': row.type,
  'name': row.name,
  'phone': row.phone,
  'address': row.address,
  'state_code': row.stateCode,
  'gstin': row.gstin,
  'is_walkin': row.isWalkin,
};
