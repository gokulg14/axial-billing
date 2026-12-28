import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/pdf/print_strings.dart';
import '../../core/utils/money.dart';
import 'invoice_layout.dart';

/// Right-aligned totals breakdown ending with the 14 pt bold grand total.
pw.Widget buildInvoiceTotalsBlock(InvoiceLayout layout) {
  final PrintStrings s = layout.strings;
  final InvoiceTotalsLayout t = layout.totals;
  return pw.Container(
    padding: const pw.EdgeInsets.all(8),
    decoration: pw.BoxDecoration(
      border: pw.Border.all(color: PdfColors.grey400, width: 0.5),
    ),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: <pw.Widget>[
        _totalRow(s['subtotal'], formatRupees(t.subtotal)),
        if (t.showDiscount)
          _totalRow(s['totalDiscount'], formatRupees(t.discount)),
        _totalRow(s['taxableValue'], formatRupees(t.taxable)),
        if (t.isInterState)
          _totalRow(s['igst'], formatRupees(t.igst))
        else ...<pw.Widget>[
          _totalRow(s['cgst'], formatRupees(t.cgst)),
          _totalRow(s['sgst'], formatRupees(t.sgst)),
        ],
        if (t.showRoundOff) _totalRow(s['roundOff'], formatRupees(t.roundOff)),
        pw.Divider(color: PdfColors.grey500, height: 8),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: <pw.Widget>[
            pw.Text(
              s['grandTotal'],
              style: const pw.TextStyle(
                fontSize: 11,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.Text(
              formatRupees(t.grandTotal),
              style: const pw.TextStyle(
                fontSize: 14,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

pw.Widget _totalRow(String label, String amount) => pw.Padding(
  padding: const pw.EdgeInsets.only(bottom: 3),
  child: pw.Row(
    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
    children: <pw.Widget>[
      pw.Text(label, style: const pw.TextStyle(fontSize: 8.5)),
      pw.Text(amount, style: const pw.TextStyle(fontSize: 8.5)),
    ],
  ),
);

/// Invoice footer notes and authorised signatory line.
pw.Widget buildInvoiceFooterBlock(InvoiceLayout layout) {
  final PrintStrings s = layout.strings;
  return pw.Row(
    crossAxisAlignment: pw.CrossAxisAlignment.end,
    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
    children: <pw.Widget>[
      pw.Expanded(
        child: layout.footerText.isEmpty
            ? pw.SizedBox()
            : pw.Text(
                layout.footerText,
                style: const pw.TextStyle(fontSize: 8.5),
              ),
      ),
      pw.SizedBox(width: 24),
      pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: <pw.Widget>[
          pw.SizedBox(height: 20),
          pw.Container(
            width: 140,
            decoration: const pw.BoxDecoration(
              border: pw.Border(top: pw.BorderSide(color: PdfColors.grey600)),
            ),
            padding: const pw.EdgeInsets.only(top: 4),
            alignment: pw.Alignment.centerRight,
            child: pw.Text(
              s['authorisedSignatory'],
              style: const pw.TextStyle(fontSize: 8.5),
            ),
          ),
        ],
      ),
    ],
  );
}
