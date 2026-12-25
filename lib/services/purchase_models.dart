import '../data/database.dart';
import 'tax_models.dart';

/// Input payload for a single purchase entry line item.
class PurchaseLineInput {
  const PurchaseLineInput({
    required this.itemId,
    required this.qtyMilli,
    required this.rate,
    this.discountValue = 0,
  });

  final int itemId;
  final int qtyMilli;

  /// Cost rate per unit in paise.
  final int rate;

  /// Follows active `discount_mode` (`percentX100` or `paise`).
  final int discountValue;
}

/// Input payload for creating or updating a purchase entry.
class PurchaseDraft {
  const PurchaseDraft({
    required this.date,
    required this.supplierId,
    required this.supplierInvoiceNo,
    required this.lines,
    this.updateItemPrices = true,
    this.notes = '',
  });

  final DateTime date;
  final int supplierId;
  final String supplierInvoiceNo;
  final List<PurchaseLineInput> lines;
  final bool updateItemPrices;
  final String notes;
}

/// Non-persistent preview of line and invoice GST totals for [PurchaseDraft].
class PurchasePreview {
  const PurchasePreview({required this.lines, required this.totals});

  final List<LineResult> lines;
  final InvoiceTotals totals;
}

/// Full purchase record including line snapshots and supplier details.
class PurchaseDetail {
  const PurchaseDetail({
    required this.purchase,
    required this.lines,
    required this.supplier,
  });

  final PurchaseInvoiceRow purchase;
  final List<PurchaseInvoiceItemRow> lines;
  final PartyRow supplier;
}

/// Summary row for the purchase register list with joined supplier metadata.
class PurchaseListRow {
  const PurchaseListRow({
    required this.purchase,
    required this.supplierName,
    required this.supplierGstin,
  });

  final PurchaseInvoiceRow purchase;
  final String supplierName;
  final String supplierGstin;
}
