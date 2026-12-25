/// Line discount calculation mode for sales and purchase entries.
enum DiscountMode { percent, amount }

/// Pure-integer GST line input.
class LineInput {
  const LineInput({
    required this.qtyMilli,
    required this.rate,
    required this.discountMode,
    required this.discountValue,
    required this.taxPercentX100,
  });

  final int qtyMilli;
  final int rate;
  final DiscountMode discountMode;

  /// Hundredths of a percent when [discountMode] is [DiscountMode.percent], or paise for [DiscountMode.amount].
  final int discountValue;

  /// Tax rate in hundredths of a percent (`1800` = 18%).
  final int taxPercentX100;
}

/// Calculated GST amounts for a single line item (all values in integer paise).
class LineResult {
  const LineResult({
    required this.gross,
    required this.discount,
    required this.taxable,
    required this.tax,
    required this.cgst,
    required this.sgst,
    required this.igst,
    required this.total,
  });

  final int gross;
  final int discount;
  final int taxable;
  final int tax;
  final int cgst;
  final int sgst;
  final int igst;
  final int total;
}

/// Calculated invoice-level GST and rounding summary (all values in integer paise).
class InvoiceTotals {
  const InvoiceTotals({
    required this.subtotal,
    required this.discountTotal,
    required this.taxableTotal,
    required this.cgst,
    required this.sgst,
    required this.igst,
    required this.roundOff,
    required this.grandTotal,
  });

  final int subtotal;
  final int discountTotal;
  final int taxableTotal;
  final int cgst;
  final int sgst;
  final int igst;
  final int roundOff;
  final int grandTotal;
}
