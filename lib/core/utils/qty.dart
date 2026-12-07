import '../errors/app_exception.dart';

final RegExp _qtyPattern = RegExp(r'^(-?)(\d+)(?:\.(\d{1,3}))?$');

/// Formats thousandth-unit [qtyMilli] without trailing decimal zeros.
String formatQty(int qtyMilli) {
  final String sign = qtyMilli < 0 ? '-' : '';
  final int absQty = qtyMilli.abs();
  final int whole = absQty ~/ 1000;
  final int frac = absQty % 1000;
  if (frac == 0) {
    return '$sign$whole';
  }
  final String fracStr = frac
      .toString()
      .padLeft(3, '0')
      .replaceFirst(RegExp(r'0+$'), '');
  return '$sign$whole.$fracStr';
}

/// Parses quantity [text] (up to 3 decimal places) into integer milli-units.
int parseQty(String text) {
  final String cleaned = text.trim().replaceAll(',', '');
  if (cleaned.isEmpty) {
    throw const AppException('Invalid quantity.');
  }
  final RegExpMatch? match = _qtyPattern.firstMatch(cleaned);
  if (match == null) {
    throw AppException('Invalid quantity: $text');
  }
  final bool isNegative = match.group(1) == '-';
  final int whole = int.parse(match.group(2)!);
  final String fracRaw = match.group(3) ?? '';
  final int frac = int.parse(fracRaw.padRight(3, '0'));
  final int total = whole * 1000 + frac;
  return isNegative ? -total : total;
}

/// Formats thousandth-unit [qtyMilli] as plain decimal text for CSV export.
String qtyToPlain(int qtyMilli) => formatQty(qtyMilli);
