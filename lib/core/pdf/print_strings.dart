/// Print-time text labels selected from the invoice language setting (`en` or `ml`).
class PrintStrings {
  const PrintStrings._(this._m);

  final Map<String, String> _m;

  /// Builds labels for [lang] (`ml` or `en`; defaults to English).
  factory PrintStrings.forLanguage(String lang) {
    if (lang.trim().toLowerCase() == 'ml') {
      return const PrintStrings._(_ml);
    }
    return const PrintStrings._(_en);
  }

  /// Returns the localized label for [key], falling back to [key].
  String operator [](String key) => _m[key] ?? key;

  /// All defined label keys in this bundle.
  Iterable<String> get keys => _m.keys;

  static const Map<String, String> _en = <String, String>{
    'taxInvoice': 'TAX INVOICE',
    'invoice': 'INVOICE',
    'billTo': 'Bill To',
    'invoiceNo': 'Invoice No',
    'date': 'Date',
    'paymentMode': 'Payment Mode',
    'placeOfSupply': 'Place of Supply',
    'no': 'No',
    'description': 'Description',
    'hsn': 'HSN',
    'qty': 'Qty',
    'rate': 'Rate',
    'discount': 'Discount',
    'taxable': 'Taxable',
    'taxPercent': 'Tax %',
    'amount': 'Amount',
    'taxSummary': 'Tax Summary',
    'subtotal': 'Subtotal',
    'totalDiscount': 'Total Discount',
    'taxableValue': 'Taxable Value',
    'cgst': 'CGST',
    'sgst': 'SGST',
    'igst': 'IGST',
    'roundOff': 'Round Off',
    'grandTotal': 'Grand Total',
    'total': 'Total',
    'amountInWords': 'Amount in Words',
    'authorisedSignatory': 'Authorised Signatory',
    'cancelled': 'CANCELLED',
    'page': 'Page',
    'of': 'of',
    'gstin': 'GSTIN',
    'phone': 'Phone',
  };

  // M9 supplies Malayalam invoice translations; keys match _en identically.
  static const Map<String, String> _ml = _en;
}
