import '../errors/app_exception.dart';

final RegExp _isoDatePattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

/// Formats [d] as ISO `YYYY-MM-DD`.
String isoDate(DateTime d) {
  final String year = d.year.toString().padLeft(4, '0');
  final String month = d.month.toString().padLeft(2, '0');
  final String day = d.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

/// Formats [dt] as local ISO timestamp `YYYY-MM-DDTHH:mm:ss` without offset.
String isoTimestamp(DateTime dt) {
  final String hh = dt.hour.toString().padLeft(2, '0');
  final String mm = dt.minute.toString().padLeft(2, '0');
  final String ss = dt.second.toString().padLeft(2, '0');
  return '${isoDate(dt)}T$hh:$mm:$ss';
}

/// Converts an ISO `YYYY-MM-DD` date string to `DD/MM/YYYY` for display.
String displayDate(String iso) {
  final String trimmed = iso.trim();
  final RegExpMatch? match = _isoDatePattern.firstMatch(trimmed);
  if (match == null) {
    throw AppException('Invalid ISO date: $iso');
  }
  return '${match.group(3)}/${match.group(2)}/${match.group(1)}';
}

/// Returns the April-to-March Indian financial year label for [d].
String financialYearLabel(DateTime d) {
  final int startYear = d.month >= 4 ? d.year : d.year - 1;
  final String endTwoDigits = ((startYear + 1) % 100).toString().padLeft(
    2,
    '0',
  );
  return '$startYear-$endTwoDigits';
}

/// Returns the first day (April 1) of the financial year immediately preceding [today]'s FY.
DateTime previousFinancialYearStart(DateTime today) {
  final int currentFyStartYear = today.month >= 4 ? today.year : today.year - 1;
  return DateTime(currentFyStartYear - 1, 4, 1);
}

/// Returns the inclusive `(start, end)` calendar bounds of [d]'s Indian financial year.
({DateTime start, DateTime end}) financialYearBounds(DateTime d) {
  final int startYear = d.month >= 4 ? d.year : d.year - 1;
  return (
    start: DateTime(startYear, 4, 1),
    end: DateTime(startYear + 1, 3, 31),
  );
}
