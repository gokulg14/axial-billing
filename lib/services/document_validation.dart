import '../core/constants/item_validation.dart';
import '../core/errors/app_exception.dart';
import '../core/session/app_user.dart';
import '../core/session/role.dart';
import '../core/utils/dates.dart';
import 'tax_models.dart';

/// Maximum number of line items allowed on a single sales or purchase document.
const int kMaxDocumentLines = 200;

/// Strips time of day from [dt] so document dates compare on calendar day only.
DateTime dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

/// Validates quantity, rate, and discount bounds on a single document line.
void validateDocumentLineValues({
  required int qtyMilli,
  required int rate,
  required int discountValue,
  required DiscountMode discountMode,
}) {
  validateItemQtyMilli(qtyMilli, allowZero: false);
  if (rate < 0) {
    throw const AppException(
      'Price cannot be negative.',
      key: 'errPriceNegative',
    );
  }
  if (rate > kMaxItemPricePaise) {
    throw const AppException(
      'Price cannot exceed 1,00,00,000.00.',
      key: 'errPriceTooHigh',
    );
  }
  if (discountValue < 0) {
    throw const AppException(
      'Discount cannot be negative.',
      key: 'errInvalidSettingValue',
    );
  }
  if (discountMode == DiscountMode.percent && discountValue > 10000) {
    throw const AppException(
      'Discount cannot be more than the line amount.',
      key: 'errDiscountTooHigh',
    );
  }
}

/// Validates and trims optional document [rawNotes] (max 500 characters).
String validateDocumentNotes(String rawNotes) {
  final String notes = rawNotes.trim();
  if (notes.length > 500) {
    throw const AppException(
      'Notes must be at most 500 characters.',
      key: 'errNotesTooLong',
    );
  }
  return notes;
}

/// Validates a draft document date against [today] and role backdate limits.
DateTime validateDocumentDate({
  required DateTime draftDate,
  required DateTime today,
  required Role role,
}) {
  final DateTime docDay = dateOnly(draftDate);
  final DateTime todayDay = dateOnly(today);
  if (docDay.isAfter(todayDay)) {
    throw const AppException(
      'The date cannot be in the future.',
      key: 'errFutureDate',
    );
  }
  if (role == Role.user) {
    if (docDay != todayDay) {
      throw const AppException(
        'You cannot use a date this old.',
        key: 'errBackdate',
      );
    }
    return docDay;
  }
  final DateTime minAllowed = previousFinancialYearStart(todayDay);
  if (docDay.isBefore(minAllowed)) {
    throw const AppException(
      'You cannot use a date this old.',
      key: 'errBackdate',
    );
  }
  return docDay;
}

/// Enforces the clock guard against [latestActiveDateIso].
void checkDocumentClockGuard({
  required String? latestActiveDateIso,
  required DateTime today,
  required AppUser actor,
  required bool confirmClockWarning,
}) {
  if (latestActiveDateIso == null) {
    return;
  }
  final String todayIso = isoDate(dateOnly(today));
  if (todayIso.compareTo(latestActiveDateIso) < 0) {
    if (actor.role == Role.user || !confirmClockWarning) {
      throw const AppException(
        'The computer date looks wrong. Please check it.',
        key: 'errClockWrong',
      );
    }
  }
}

/// Validates that an edited document's [newDate] stays in the same FY as [storedDateIso].
void validateSameDocumentFy(String storedDateIso, DateTime newDate) {
  final DateTime stored = DateTime.parse(storedDateIso);
  if (financialYearLabel(stored) != financialYearLabel(dateOnly(newDate))) {
    throw const AppException(
      'Edited document date must be in the same financial year.',
      key: 'errDateOtherYear',
    );
  }
}

/// Validates and trims a cancellation [rawReason] (1 to 200 characters).
String validateDocumentCancelReason(String rawReason) {
  final String trimmed = rawReason.trim();
  if (trimmed.isEmpty || trimmed.length > 200) {
    throw const AppException(
      'A reason (1 to 200 characters) is required.',
      key: 'errReasonRequired',
    );
  }
  return trimmed;
}

/// Appends `[Cancelled: <reason>]` to [existingNotes], capped at 500 characters.
String appendDocumentCancelReason(String existingNotes, String reason) {
  final String tag = '[Cancelled: $reason]';
  final String existing = existingNotes.trim();
  final String combined = existing.isEmpty ? tag : '$existing $tag';
  if (combined.length <= 500) {
    return combined;
  }
  return combined.substring(0, 500);
}
