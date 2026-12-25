import '../core/constants/item_validation.dart';
import '../core/errors/app_exception.dart';
import '../core/session/app_user.dart';
import '../core/session/role.dart';
import '../core/utils/dates.dart';
import '../data/database.dart';
import 'sales_models.dart';
import 'tax_models.dart';

/// Allowed `sales_invoices.payment_mode` values.
const Set<String> kAllowedPaymentModes = <String>{
  'cash',
  'upi',
  'card',
  'credit',
};

/// Maximum number of line items allowed on a single invoice.
const int kMaxDocumentLines = 200;

/// Strips time of day from [dt] so document dates compare on calendar day only.
DateTime dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

/// Validates and normalizes line-level quantities, rates, and discount bounds.
void validateSalesLineInputs(
  List<SalesLineInput> lines,
  DiscountMode discountMode,
) {
  if (lines.isEmpty) {
    throw const AppException('Add at least one item.', key: 'errNoLines');
  }
  if (lines.length > kMaxDocumentLines) {
    throw const AppException(
      'At most 200 items can be added to a document.',
      key: 'errTooManyLines',
    );
  }
  for (final SalesLineInput line in lines) {
    validateItemQtyMilli(line.qtyMilli, allowZero: false);
    if (line.rate < 0) {
      throw const AppException(
        'Price cannot be negative.',
        key: 'errPriceNegative',
      );
    }
    if (line.rate > kMaxItemPricePaise) {
      throw const AppException(
        'Price cannot exceed 1,00,00,000.00.',
        key: 'errPriceTooHigh',
      );
    }
    if (line.discountValue < 0) {
      throw const AppException(
        'Discount cannot be negative.',
        key: 'errInvalidSettingValue',
      );
    }
    if (discountMode == DiscountMode.percent && line.discountValue > 10000) {
      throw const AppException(
        'Discount cannot be more than the line amount.',
        key: 'errDiscountTooHigh',
      );
    }
  }
}

/// Validates and normalizes [rawMode] (`cash`, `upi`, `card`, or `credit`).
String validatePaymentMode(String rawMode) {
  final String mode = rawMode.trim().toLowerCase();
  if (!kAllowedPaymentModes.contains(mode)) {
    throw const AppException(
      'Select a valid payment mode.',
      key: 'errInvalidPaymentMode',
    );
  }
  return mode;
}

/// Validates and trims optional invoice [rawNotes] (max 500 characters).
String validateSalesNotes(String rawNotes) {
  final String notes = rawNotes.trim();
  if (notes.length > 500) {
    throw const AppException(
      'Notes must be at most 500 characters.',
      key: 'errNotesTooLong',
    );
  }
  return notes;
}

/// Validates a draft document date against today and role backdate limits.
DateTime validateSalesDate({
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
  final int currentFyStartYear = todayDay.month >= 4
      ? todayDay.year
      : todayDay.year - 1;
  final DateTime minAllowed = DateTime(currentFyStartYear - 1, 4, 1);
  if (docDay.isBefore(minAllowed)) {
    throw const AppException(
      'You cannot use a date this old.',
      key: 'errBackdate',
    );
  }
  return docDay;
}

/// Enforces the clock guard against [latestActiveDateIso].
void checkSalesClockGuard({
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

/// Validates that an edited invoice's [newDate] stays in the same FY as [storedDateIso].
void validateSameFinancialYear(String storedDateIso, DateTime newDate) {
  final DateTime stored = DateTime.parse(storedDateIso);
  if (financialYearLabel(stored) != financialYearLabel(dateOnly(newDate))) {
    throw const AppException(
      'Edited document date must be in the same financial year.',
      key: 'errDateOtherYear',
    );
  }
}

/// Validates and trims a cancellation [rawReason] (1 to 200 characters).
String validateCancelReason(String rawReason) {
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
String appendCancellationReason(String existingNotes, String reason) {
  final String tag = '[Cancelled: $reason]';
  final String existing = existingNotes.trim();
  final String combined = existing.isEmpty ? tag : '$existing $tag';
  if (combined.length <= 500) {
    return combined;
  }
  return combined.substring(0, 500);
}

/// Serializes an invoice header and lines for audit logs.
Map<String, Object?> saleAuditMap(
  SalesInvoiceRow invoice,
  List<SalesInvoiceItemRow> lines,
) {
  return <String, Object?>{
    'invoice_no': invoice.invoiceNo,
    'invoice_date': invoice.invoiceDate,
    'party_id': invoice.partyId,
    'status': invoice.status,
    'subtotal': invoice.subtotal,
    'discount_total': invoice.discountTotal,
    'taxable_total': invoice.taxableTotal,
    'cgst_total': invoice.cgstTotal,
    'sgst_total': invoice.sgstTotal,
    'igst_total': invoice.igstTotal,
    'round_off': invoice.roundOff,
    'grand_total': invoice.grandTotal,
    'payment_mode': invoice.paymentMode,
    'notes': invoice.notes,
    'lines': lines
        .map(
          (SalesInvoiceItemRow l) => <String, Object?>{
            'item_id': l.itemId,
            'item_name': l.itemName,
            'hsn': l.hsn,
            'unit': l.unit,
            'qty_milli': l.qtyMilli,
            'rate': l.rate,
            'discount': l.discount,
            'tax_percent_x100': l.taxPercentX100,
            'taxable': l.taxable,
            'cgst': l.cgst,
            'sgst': l.sgst,
            'igst': l.igst,
            'line_total': l.lineTotal,
            'cost_price': l.costPrice,
          },
        )
        .toList(),
  };
}
