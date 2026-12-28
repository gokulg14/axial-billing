import '../../core/india/states.dart';
import '../../core/pdf/print_strings.dart';
import '../../core/utils/amount_in_words.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/qty.dart';
import '../../data/database.dart';
import '../sales_models.dart';

/// Customer details formatted for A4 invoice printing.
class InvoiceCustomerLayout {
  const InvoiceCustomerLayout({
    required this.name,
    required this.address,
    required this.phone,
    required this.gstin,
    required this.state,
    required this.isWalkin,
  });

  final String name;
  final String address;
  final String phone;
  final String gstin;
  final String state;
  final bool isWalkin;
}

/// Stored line item values formatted for A4 invoice printing.
class InvoiceLineLayout {
  const InvoiceLineLayout({
    required this.no,
    required this.description,
    required this.hsn,
    required this.qtyText,
    required this.rate,
    required this.discount,
    required this.taxable,
    required this.taxPercentText,
    required this.amount,
  });

  final int no;
  final String description;
  final String hsn;
  final String qtyText;
  final int rate;
  final int discount;
  final int taxable;
  final String taxPercentText;
  final int amount;
}

/// Aggregated stored tax values grouped by tax slab for A4 invoice printing.
class InvoiceTaxSummaryRow {
  const InvoiceTaxSummaryRow({
    required this.taxPercentX100,
    required this.taxPercentText,
    required this.taxable,
    required this.cgst,
    required this.sgst,
    required this.igst,
  });

  final int taxPercentX100;
  final String taxPercentText;
  final int taxable;
  final int cgst;
  final int sgst;
  final int igst;
}

/// Stored invoice totals formatted for A4 invoice printing.
class InvoiceTotalsLayout {
  const InvoiceTotalsLayout({
    required this.subtotal,
    required this.discount,
    required this.taxable,
    required this.cgst,
    required this.sgst,
    required this.igst,
    required this.roundOff,
    required this.grandTotal,
  });

  final int subtotal;
  final int discount;
  final int taxable;
  final int cgst;
  final int sgst;
  final int igst;
  final int roundOff;
  final int grandTotal;

  bool get showRoundOff => roundOff != 0;
  bool get showDiscount => discount > 0;
  bool get isInterState => igst > 0;
}

/// Pure printable layout model for an A4 tax invoice (all values from stored records).
class InvoiceLayout {
  const InvoiceLayout({
    required this.companyName,
    required this.companyAddress,
    required this.companyPhone,
    required this.companyEmail,
    required this.companyGstin,
    required this.hasGstin,
    required this.title,
    required this.invoiceNo,
    required this.dateDisplay,
    required this.paymentMode,
    required this.placeOfSupply,
    required this.customer,
    required this.lines,
    required this.taxSummary,
    required this.totals,
    required this.amountInWordsText,
    required this.footerText,
    required this.isCancelled,
    required this.logoPath,
    required this.strings,
  });

  final String companyName;
  final String companyAddress;
  final String companyPhone;
  final String companyEmail;
  final String companyGstin;
  final bool hasGstin;
  final String title;
  final String invoiceNo;
  final String dateDisplay;
  final String paymentMode;
  final String placeOfSupply;
  final InvoiceCustomerLayout customer;
  final List<InvoiceLineLayout> lines;
  final List<InvoiceTaxSummaryRow> taxSummary;
  final InvoiceTotalsLayout totals;
  final String amountInWordsText;
  final String footerText;
  final bool isCancelled;
  final String? logoPath;
  final PrintStrings strings;

  bool get hasAnyDiscount =>
      lines.any((InvoiceLineLayout line) => line.discount > 0);
}

/// Builds [InvoiceLayout] strictly from stored [InvoiceDetail] and [CompanyRow] values.
class InvoiceLayoutBuilder {
  const InvoiceLayoutBuilder._();

  /// Creates an [InvoiceLayout] without recalculating any money or tax figures.
  static InvoiceLayout fromDetail(
    InvoiceDetail detail,
    CompanyRow company,
    String companyStateName,
    PrintStrings strings,
  ) {
    final SalesInvoiceRow inv = detail.invoice;
    final PartyRow party = detail.party;
    final String gstin = company.gstin.trim();
    final bool hasGstin = gstin.isNotEmpty;
    final bool isWalkin = party.isWalkin == 1;
    final String partyStateName = party.stateCode.trim().isNotEmpty
        ? (kIndianStates[party.stateCode] ?? party.stateCode)
        : '';
    final String placeOfSupply = partyStateName.isNotEmpty
        ? partyStateName
        : companyStateName;

    final InvoiceCustomerLayout customer = isWalkin
        ? InvoiceCustomerLayout(
            name: party.name,
            address: '',
            phone: '',
            gstin: '',
            state: '',
            isWalkin: true,
          )
        : InvoiceCustomerLayout(
            name: party.name,
            address: party.address,
            phone: party.phone,
            gstin: party.gstin,
            state: partyStateName,
            isWalkin: false,
          );

    final List<InvoiceLineLayout> lines = <InvoiceLineLayout>[];
    final Map<int, _TaxAcc> taxBuckets = <int, _TaxAcc>{};
    for (int i = 0; i < detail.lines.length; i++) {
      final SalesInvoiceItemRow line = detail.lines[i];
      lines.add(
        InvoiceLineLayout(
          no: i + 1,
          description: line.itemName,
          hsn: line.hsn,
          qtyText: '${formatQty(line.qtyMilli)} ${line.unit}'.trim(),
          rate: line.rate,
          discount: line.discount,
          taxable: line.taxable,
          taxPercentText: formatTaxPercentText(line.taxPercentX100),
          amount: line.lineTotal,
        ),
      );
      final _TaxAcc acc = taxBuckets.putIfAbsent(
        line.taxPercentX100,
        _TaxAcc.new,
      );
      acc.taxable += line.taxable;
      acc.cgst += line.cgst;
      acc.sgst += line.sgst;
      acc.igst += line.igst;
    }

    final List<int> rates = taxBuckets.keys.toList()..sort();
    final List<InvoiceTaxSummaryRow> taxSummary = <InvoiceTaxSummaryRow>[
      for (final int pct in rates)
        InvoiceTaxSummaryRow(
          taxPercentX100: pct,
          taxPercentText: formatTaxPercentText(pct),
          taxable: taxBuckets[pct]!.taxable,
          cgst: taxBuckets[pct]!.cgst,
          sgst: taxBuckets[pct]!.sgst,
          igst: taxBuckets[pct]!.igst,
        ),
    ];

    return InvoiceLayout(
      companyName: company.name,
      companyAddress: company.address,
      companyPhone: company.phone,
      companyEmail: company.email,
      companyGstin: gstin,
      hasGstin: hasGstin,
      title: hasGstin ? strings['taxInvoice'] : strings['invoice'],
      invoiceNo: inv.invoiceNo,
      dateDisplay: displayDate(inv.invoiceDate),
      paymentMode: formatPaymentModeLabel(inv.paymentMode),
      placeOfSupply: placeOfSupply,
      customer: customer,
      lines: lines,
      taxSummary: taxSummary,
      totals: InvoiceTotalsLayout(
        subtotal: inv.subtotal,
        discount: inv.discountTotal,
        taxable: inv.taxableTotal,
        cgst: inv.cgstTotal,
        sgst: inv.sgstTotal,
        igst: inv.igstTotal,
        roundOff: inv.roundOff,
        grandTotal: inv.grandTotal,
      ),
      amountInWordsText: amountInWords(inv.grandTotal),
      footerText: company.invoiceFooter,
      isCancelled: inv.status == 'cancelled',
      logoPath: company.logoPath,
      strings: strings,
    );
  }
}

/// Formats stored `taxPercentX100` (`1800` -> `18%`, `250` -> `2.5%`).
String formatTaxPercentText(int percentX100) {
  final int whole = percentX100 ~/ 100;
  final int frac = percentX100 % 100;
  if (frac == 0) {
    return '$whole%';
  }
  final String fracText = frac
      .toString()
      .padLeft(2, '0')
      .replaceFirst(RegExp(r'0+$'), '');
  return '$whole.$fracText%';
}

/// Formats stored payment mode token (`cash`/`upi`/`card`/`credit`) for printing.
String formatPaymentModeLabel(String mode) {
  switch (mode.trim().toLowerCase()) {
    case 'upi':
      return 'UPI';
    case 'cash':
      return 'Cash';
    case 'card':
      return 'Card';
    case 'credit':
      return 'Credit';
    default:
      return mode;
  }
}

class _TaxAcc {
  int taxable = 0;
  int cgst = 0;
  int sgst = 0;
  int igst = 0;
}
