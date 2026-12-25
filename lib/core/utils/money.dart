import '../errors/app_exception.dart';

final RegExp _rupeesPattern = RegExp(r'^(-?)(\d+)(?:\.(\d{1,2}))?$');

/// Formats integer [paise] using Indian digit grouping (e.g. `1,23,456.78`).
String formatRupees(int paise) {
  final String sign = paise < 0 ? '-' : '';
  final int absPaise = paise.abs();
  final int whole = absPaise ~/ 100;
  final String frac = (absPaise % 100).toString().padLeft(2, '0');
  return '$sign${_indianGroup(whole.toString())}.$frac';
}

/// Parses rupee [text] (with optional commas) into integer paise.
int parseRupees(String text) {
  final String cleaned = text.trim().replaceAll(',', '');
  if (cleaned.isEmpty) {
    throw const AppException('Invalid rupee amount.');
  }
  final RegExpMatch? match = _rupeesPattern.firstMatch(cleaned);
  if (match == null) {
    throw AppException('Invalid rupee amount: $text');
  }
  final bool isNegative = match.group(1) == '-';
  final int whole = int.parse(match.group(2)!);
  final String fracRaw = match.group(3) ?? '';
  final int frac = int.parse(fracRaw.padRight(2, '0'));
  final int total = whole * 100 + frac;
  return isNegative ? -total : total;
}

/// Formats integer [paise] without thousands grouping for CSV export.
String paiseToPlain(int paise) {
  final String sign = paise < 0 ? '-' : '';
  final int absPaise = paise.abs();
  final int whole = absPaise ~/ 100;
  final String frac = (absPaise % 100).toString().padLeft(2, '0');
  return '$sign$whole.$frac';
}

/// Rounds [value] to the nearest integer, with halves rounded away from zero.
int roundHalfUp(num value) {
  if (value is int) {
    return value;
  }
  if (!value.isFinite) {
    throw const AppException('Cannot round non-finite number.');
  }
  return value.round();
}

/// Divides non-negative [numerator] by positive [denominator], rounding halves up.
int divRoundHalfUp(int numerator, int denominator) {
  if (numerator < 0 || denominator <= 0) {
    throw ArgumentError(
      'divRoundHalfUp requires a non-negative numerator and positive denominator.',
    );
  }
  final int quotient = numerator ~/ denominator;
  final int remainder = numerator % denominator;
  if (remainder == 0) {
    return quotient;
  }
  final int halfUpThreshold = (denominator ~/ 2) + (denominator % 2);
  return remainder >= halfUpThreshold ? quotient + 1 : quotient;
}

String _indianGroup(String digits) {
  if (digits.length <= 3) {
    return digits;
  }
  final String lastThree = digits.substring(digits.length - 3);
  String rest = digits.substring(0, digits.length - 3);
  final List<String> groups = <String>[];
  while (rest.length > 2) {
    groups.add(rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) {
    groups.add(rest);
  }
  return '${groups.reversed.join(',')},$lastThree';
}
