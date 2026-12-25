import '../core/errors/app_exception.dart';
import '../data/database.dart';
import 'document_validation.dart';
import 'purchase_models.dart';
import 'tax_models.dart';

export 'document_validation.dart';

/// Validates and trims [rawInvoiceNo] (1 to 30 characters).
String validateSupplierInvoiceNo(String rawInvoiceNo) {
  final String trimmed = rawInvoiceNo.trim();
  if (trimmed.isEmpty || trimmed.length > 30) {
    throw const AppException(
      'Supplier invoice number (1 to 30 characters) is required.',
      key: 'errSupplierInvoiceRequired',
    );
  }
  return trimmed;
}

/// Validates purchase line count (`1..200`) and each line's qty, rate, and discount.
void validatePurchaseLineInputs(
  List<PurchaseLineInput> lines,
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
  for (final PurchaseLineInput line in lines) {
    validateDocumentLineValues(
      qtyMilli: line.qtyMilli,
      rate: line.rate,
      discountValue: line.discountValue,
      discountMode: discountMode,
    );
  }
}

/// Computes `roundHalfUp((taxablePaise * 1000) / qtyMilli)` using [BigInt] to
/// prevent 63-bit overflow on large amounts.
int computeNetUnitCostPaise(int taxablePaise, int qtyMilli) {
  final BigInt numerator = BigInt.from(taxablePaise) * BigInt.from(1000);
  final BigInt denom = BigInt.from(qtyMilli);
  final BigInt quotient = numerator ~/ denom;
  final BigInt remainder = numerator % denom;
  final BigInt rounded = remainder == BigInt.zero
      ? quotient
      : (remainder * BigInt.two >= denom ? quotient + BigInt.one : quotient);
  return rounded.toInt();
}

/// Serializes a purchase header and lines for audit logs.
Map<String, Object?> purchaseAuditMap(
  PurchaseInvoiceRow purchase,
  List<PurchaseInvoiceItemRow> lines,
) {
  return <String, Object?>{
    'entry_no': purchase.entryNo,
    'supplier_id': purchase.supplierId,
    'supplier_invoice_no': purchase.supplierInvoiceNo,
    'invoice_date': purchase.invoiceDate,
    'status': purchase.status,
    'subtotal': purchase.subtotal,
    'discount_total': purchase.discountTotal,
    'taxable_total': purchase.taxableTotal,
    'cgst_total': purchase.cgstTotal,
    'sgst_total': purchase.sgstTotal,
    'igst_total': purchase.igstTotal,
    'round_off': purchase.roundOff,
    'grand_total': purchase.grandTotal,
    'notes': purchase.notes,
    'lines': lines
        .map(
          (PurchaseInvoiceItemRow l) => <String, Object?>{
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
          },
        )
        .toList(),
  };
}
