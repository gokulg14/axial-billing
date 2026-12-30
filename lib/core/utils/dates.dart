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

/// Formats a [DateTime] as `DD/MM/YYYY HH:mm` for screen display.
String displayDateTime(DateTime dt) {
  final String d = dt.day.toString().padLeft(2, '0');
  final String m = dt.month.toString().padLeft(2, '0');
  final String y = dt.year.toString().padLeft(4, '0');
  final String hh = dt.hour.toString().padLeft(2, '0');
  final String mm = dt.minute.toString().padLeft(2, '0');
  return '$d/$m/$y $hh:$mm';
}

/// Converts a local ISO timestamp (`YYYY-MM-DDTHH:mm:ss`) to `DD/MM/YYYY HH:mm`.
String displayTimestamp(String isoTs) {
  final DateTime? dt = DateTime.tryParse(isoTs.trim());
  if (dt == null) return isoTs;
  return displayDateTime(dt);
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

/// Inclusive ISO date range (`YYYY-MM-DD`).
class DateRange {
  const DateRange(this.from, this.to);

  final String from;
  final String to;
}

/// Validates whether [input] is a strict calendar ISO date `YYYY-MM-DD`.
bool isValidIsoDate(String input) {
  final String trimmed = input.trim();
  final RegExpMatch? match = _isoDatePattern.firstMatch(trimmed);
  if (match == null) {
    return false;
  }
  final int year = int.parse(match.group(1)!);
  final int month = int.parse(match.group(2)!);
  final int day = int.parse(match.group(3)!);
  if (month < 1 || month > 12 || day < 1 || day > 31) {
    return false;
  }
  final DateTime parsed = DateTime(year, month, day);
  return parsed.year == year && parsed.month == month && parsed.day == day;
}

/// Returns today's single-day range.
DateRange todayRange(DateTime today) {
  final String d = isoDate(today);
  return DateRange(d, d);
}

/// Returns the full calendar month range containing [today].
DateRange thisMonthRange(DateTime today) {
  final DateTime first = DateTime(today.year, today.month, 1);
  final DateTime last = DateTime(today.year, today.month + 1, 0);
  return DateRange(isoDate(first), isoDate(last));
}

/// Returns the full previous calendar month range (handles January -> previous December).
DateRange lastMonthRange(DateTime today) {
  final DateTime first = DateTime(today.year, today.month - 1, 1);
  final DateTime last = DateTime(today.year, today.month, 0);
  return DateRange(isoDate(first), isoDate(last));
}

/// Returns the current Indian financial year range from April 1 up to [today].
DateRange thisFinancialYearRange(DateTime today) {
  final int startYear = today.month >= 4 ? today.year : today.year - 1;
  return DateRange(isoDate(DateTime(startYear, 4, 1)), isoDate(today));
}

/// Returns the inclusive `(start, end)` calendar bounds of [d]'s Indian financial year.
({DateTime start, DateTime end}) financialYearBounds(DateTime d) {
  final int startYear = d.month >= 4 ? d.year : d.year - 1;
  return (
    start: DateTime(startYear, 4, 1),
    end: DateTime(startYear + 1, 3, 31),
  );
}
