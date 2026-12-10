import '../errors/app_exception.dart';

final RegExp _usernamePattern = RegExp(r'^[a-z0-9._-]{3,30}$');

/// Normalizes and validates [raw] username per Product Rules section 4.
String validateAndNormalizeUsername(String raw) {
  final String normalized = raw.trim().toLowerCase();
  if (normalized.isEmpty) {
    throw const AppException(
      'Username is required.',
      key: 'errRequired',
      params: <String, String>{'field': 'Username'},
    );
  }
  if (!_usernamePattern.hasMatch(normalized)) {
    throw const AppException(
      'Username must be 3 to 30 characters (letters, digits, dot, dash, underscore).',
      key: 'errInvalidUsername',
    );
  }
  return normalized;
}

/// Trims and validates [raw] full name per Product Rules section 4.
String validateFullName(String raw) {
  final String trimmed = raw.trim();
  if (trimmed.isEmpty) {
    throw const AppException(
      'Full name is required.',
      key: 'errRequired',
      params: <String, String>{'field': 'Full name'},
    );
  }
  if (trimmed.length > 100) {
    throw const AppException(
      'Name must be at most 100 characters.',
      key: 'errNameTooLong',
    );
  }
  return trimmed;
}

/// Validates [password] length per Product Rules section 4 (6 to 64 chars).
void validatePassword(String password) {
  if (password.length < 6) {
    throw const AppException(
      'Password must be at least 6 characters.',
      key: 'errPasswordShort',
    );
  }
  if (password.length > 64) {
    throw const AppException(
      'Password must be at most 64 characters.',
      key: 'errPasswordLong',
    );
  }
}

/// Formats [dt] as local ISO 8601 timestamp without offset (`YYYY-MM-DDTHH:MM:SS`).
String localIsoTimestamp(DateTime dt) {
  final String y = dt.year.toString().padLeft(4, '0');
  final String m = dt.month.toString().padLeft(2, '0');
  final String d = dt.day.toString().padLeft(2, '0');
  final String hh = dt.hour.toString().padLeft(2, '0');
  final String mm = dt.minute.toString().padLeft(2, '0');
  final String ss = dt.second.toString().padLeft(2, '0');
  return '$y-$m-$d'
      'T'
      '$hh:$mm:$ss';
}
