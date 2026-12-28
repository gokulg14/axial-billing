import '../../core/pdf/print_strings.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/qty.dart';
import '../../data/database.dart';
import '../sales_models.dart';
import 'invoice_layout.dart';

/// Stored line item formatted for 58 mm / 80 mm thermal receipts.
class ReceiptItemLayout {
  const ReceiptItemLayout({
    required this.name,
    required this.qtyText,
    required this.rate,
    required this.amount,
  });

  final String name;
  final String qtyText;
  final int rate;
  final int amount;
}

/// Pure printable layout model for an 80 mm or 58 mm thermal sales receipt.
class ReceiptLayout {
  const ReceiptLayout({
    required this.companyName,
    required this.companyAddress,
    required this.companyPhone,
    required this.companyGstin,
    required this.invoiceNo,
    required this.dateDisplay,
    required this.customerName,
    required this.items,
    required this.taxable,
    required this.cgst,
    required this.sgst,
    required this.igst,
    required this.roundOff,
    required this.total,
    required this.paymentMode,
    required this.footerText,
    required this.widthMm,
    required this.isCancelled,
    required this.strings,
  });

  final String companyName;
  final String companyAddress;
  final String companyPhone;
  final String companyGstin;
  final String invoiceNo;
  final String dateDisplay;
  final String? customerName;
  final List<ReceiptItemLayout> items;
  final int taxable;
  final int cgst;
  final int sgst;
  final int igst;
  final int roundOff;
  final int total;
  final String paymentMode;
  final String footerText;
  final int widthMm;
  final bool isCancelled;
  final PrintStrings strings;

  bool get showRoundOff => roundOff != 0;
  bool get isInterState => igst > 0;
}

/// Builds [ReceiptLayout] strictly from stored [InvoiceDetail] and [CompanyRow] values.
class ReceiptLayoutBuilder {
  const ReceiptLayoutBuilder._();

  /// Creates a [ReceiptLayout] for [widthMm] (`58` or `80`) without recalculating amounts.
  static ReceiptLayout fromDetail(
    InvoiceDetail detail,
    CompanyRow company,
    PrintStrings strings, {
    int widthMm = 80,
  }) {
    final SalesInvoiceRow inv = detail.invoice;
    final PartyRow party = detail.party;
    return ReceiptLayout(
      companyName: company.name,
      companyAddress: company.address,
      companyPhone: company.phone,
      companyGstin: company.gstin.trim(),
      invoiceNo: inv.invoiceNo,
      dateDisplay: displayDate(inv.invoiceDate),
      customerName: party.isWalkin == 1 ? null : party.name,
      items: <ReceiptItemLayout>[
        for (final SalesInvoiceItemRow line in detail.lines)
          ReceiptItemLayout(
            name: line.itemName,
            qtyText: '${formatQty(line.qtyMilli)} ${line.unit}'.trim(),
            rate: line.rate,
            amount: line.lineTotal,
          ),
      ],
      taxable: inv.taxableTotal,
      cgst: inv.cgstTotal,
      sgst: inv.sgstTotal,
      igst: inv.igstTotal,
      roundOff: inv.roundOff,
      total: inv.grandTotal,
      paymentMode: formatPaymentModeLabel(inv.paymentMode),
      footerText: company.invoiceFooter,
      widthMm: widthMm == 58 ? 58 : 80,
      isCancelled: inv.status == 'cancelled',
      strings: strings,
    );
  }
}
