import '../data/database.dart';
import 'tax_models.dart';

/// Input payload for a single sales invoice line item.
class SalesLineInput {
  const SalesLineInput({
    required this.itemId,
    required this.qtyMilli,
    required this.rate,
    this.discountValue = 0,
  });

  final int itemId;
  final int qtyMilli;
  final int rate;

  /// Follows the active `discount_mode` setting (percent x100 or paise amount).
  final int discountValue;
}

/// Input payload for creating or updating a sales invoice.
class SalesDraft {
  const SalesDraft({
    required this.date,
    required this.partyId,
    required this.lines,
    this.paymentMode = 'cash',
    this.notes = '',
  });

  final DateTime date;
  final int partyId;
  final List<SalesLineInput> lines;
  final String paymentMode;
  final String notes;
}

/// Non-persistent preview of line and invoice GST totals for [SalesDraft].
class SalesPreview {
  const SalesPreview({required this.lines, required this.totals});

  final List<LineResult> lines;
  final InvoiceTotals totals;
}

/// Full sales invoice record including line snapshots and party details.
class InvoiceDetail {
  const InvoiceDetail({
    required this.invoice,
    required this.lines,
    required this.party,
  });

  final SalesInvoiceRow invoice;
  final List<SalesInvoiceItemRow> lines;
  final PartyRow party;
}

/// Summary row for the sales register list with joined customer metadata.
class InvoiceListRow {
  const InvoiceListRow({
    required this.invoice,
    required this.partyName,
    required this.partyGstin,
  });

  final SalesInvoiceRow invoice;
  final String partyName;
  final String partyGstin;
}
