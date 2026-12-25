import '../core/errors/app_exception.dart';
import '../core/utils/money.dart';
import 'tax_models.dart';

/// Maximum gross amount allowed on a single invoice line (`100000000000` paise).
const int kMaxLineGrossPaise = 100000000000;

/// Maximum grand total allowed on a single invoice (`1000000000000` paise).
const int kMaxInvoiceGrandTotalPaise = 1000000000000;

/// Pure-Dart integer GST calculator for line items and invoices.
class TaxService {
  const TaxService();

  /// Returns `true` when [partyState] is null/empty or matches [companyState].
  bool isSameState(String companyState, String? partyState) {
    final String party = (partyState ?? '').trim();
    return party.isEmpty || party == companyState.trim();
  }

  /// Calculates GST amounts for a single [line] using exact integer arithmetic.
  LineResult calcLine(
    LineInput line, {
    required bool pricesIncludeTax,
    required bool sameState,
  }) {
    _validateLineInputs(line);

    final int gross = _mulDivHalfUp(
      line.qtyMilli,
      line.rate,
      1000,
      maxAllowed: kMaxLineGrossPaise,
    );

    final int discount = switch (line.discountMode) {
      DiscountMode.percent => _mulDivHalfUp(gross, line.discountValue, 10000),
      DiscountMode.amount => line.discountValue,
    };
    if (discount > gross) {
      throw const AppException(
        'Discount cannot be more than the line amount.',
        key: 'errDiscountTooHigh',
      );
    }

    final int net = gross - discount;
    final int taxable;
    final int tax;
    if (pricesIncludeTax) {
      taxable = _mulDivHalfUp(net, 10000, 10000 + line.taxPercentX100);
      tax = net - taxable;
    } else {
      taxable = net;
      tax = _mulDivHalfUp(taxable, line.taxPercentX100, 10000);
    }

    final int cgst;
    final int sgst;
    final int igst;
    if (sameState) {
      cgst = tax ~/ 2;
      sgst = tax - cgst;
      igst = 0;
    } else {
      igst = tax;
      cgst = 0;
      sgst = 0;
    }

    return LineResult(
      gross: gross,
      discount: discount,
      taxable: taxable,
      tax: tax,
      cgst: cgst,
      sgst: sgst,
      igst: igst,
      total: taxable + tax,
    );
  }

  /// Aggregates [lines] into invoice totals and applies optional rupee round-off.
  InvoiceTotals calcInvoice(List<LineResult> lines, {required bool roundOff}) {
    BigInt subtotalBig = BigInt.zero;
    BigInt discountBig = BigInt.zero;
    BigInt taxableBig = BigInt.zero;
    BigInt cgstBig = BigInt.zero;
    BigInt sgstBig = BigInt.zero;
    BigInt igstBig = BigInt.zero;

    for (final LineResult line in lines) {
      subtotalBig += BigInt.from(line.gross);
      discountBig += BigInt.from(line.discount);
      taxableBig += BigInt.from(line.taxable);
      cgstBig += BigInt.from(line.cgst);
      sgstBig += BigInt.from(line.sgst);
      igstBig += BigInt.from(line.igst);
    }

    final BigInt rawBig = taxableBig + cgstBig + sgstBig + igstBig;
    final BigInt maxGrandBig = BigInt.from(kMaxInvoiceGrandTotalPaise);
    if (rawBig < BigInt.zero) {
      throw const AppException(
        'Price cannot be negative.',
        key: 'errPriceNegative',
      );
    }
    if (rawBig > maxGrandBig) {
      throw const AppException(
        'Amount exceeds the maximum allowed limit.',
        key: 'errAmountTooHigh',
      );
    }

    final int raw = rawBig.toInt();
    final int grandTotal;
    final int roundOffDiff;
    if (roundOff) {
      grandTotal = divRoundHalfUp(raw, 100) * 100;
      if (grandTotal > kMaxInvoiceGrandTotalPaise) {
        throw const AppException(
          'Amount exceeds the maximum allowed limit.',
          key: 'errAmountTooHigh',
        );
      }
      roundOffDiff = grandTotal - raw;
    } else {
      grandTotal = raw;
      roundOffDiff = 0;
    }

    return InvoiceTotals(
      subtotal: subtotalBig.toInt(),
      discountTotal: discountBig.toInt(),
      taxableTotal: taxableBig.toInt(),
      cgst: cgstBig.toInt(),
      sgst: sgstBig.toInt(),
      igst: igstBig.toInt(),
      roundOff: roundOffDiff,
      grandTotal: grandTotal,
    );
  }

  void _validateLineInputs(LineInput line) {
    if (line.qtyMilli <= 0) {
      throw const AppException(
        'Quantity must be more than zero.',
        key: 'errQtyZero',
      );
    }
    if (line.rate < 0) {
      throw const AppException(
        'Price cannot be negative.',
        key: 'errPriceNegative',
      );
    }
    if (line.discountValue < 0) {
      throw const AppException(
        'Discount cannot be negative.',
        key: 'errInvalidSettingValue',
      );
    }
    if (line.discountMode == DiscountMode.percent &&
        line.discountValue > 10000) {
      throw const AppException(
        'Discount cannot be more than the line amount.',
        key: 'errDiscountTooHigh',
      );
    }
    if (line.taxPercentX100 < 0 || line.taxPercentX100 > 10000) {
      throw const AppException(
        'Tax percent must be between 0 and 100.',
        key: 'errInvalidSettingValue',
      );
    }
  }

  int _mulDivHalfUp(int a, int b, int denominator, {int? maxAllowed}) {
    final BigInt product = BigInt.from(a) * BigInt.from(b);
    final BigInt denom = BigInt.from(denominator);
    final BigInt quotient = product ~/ denom;
    final BigInt remainder = product % denom;
    final BigInt rounded = remainder == BigInt.zero
        ? quotient
        : (remainder * BigInt.two >= denom ? quotient + BigInt.one : quotient);
    if (maxAllowed != null && rounded > BigInt.from(maxAllowed)) {
      throw const AppException(
        'Amount exceeds the maximum allowed limit.',
        key: 'errAmountTooHigh',
      );
    }
    return rounded.toInt();
  }
}
