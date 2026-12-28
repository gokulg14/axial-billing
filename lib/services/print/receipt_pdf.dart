import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/pdf/print_strings.dart';
import '../../core/utils/money.dart';
import 'receipt_layout.dart';

/// Returns the thermal roll page format (`roll57` or `roll80`) with 3 mm margins.
PdfPageFormat receiptPageFormat(int widthMm) {
  final PdfPageFormat base = widthMm == 58
      ? PdfPageFormat.roll57
      : PdfPageFormat.roll80;
  const double margin = 3 * PdfPageFormat.mm;
  return base.copyWith(
    marginLeft: margin,
    marginRight: margin,
    marginTop: margin,
    marginBottom: margin,
  );
}

/// Renders an 80 mm or 58 mm continuous-roll receipt PDF from [layout].
Future<Uint8List> buildReceiptPdf(
  ReceiptLayout layout,
  pw.ThemeData theme,
) async {
  final pw.Document doc = pw.Document(theme: theme);
  final PdfPageFormat fmt = receiptPageFormat(layout.widthMm);
  final PrintStrings s = layout.strings;
  const pw.TextStyle body = pw.TextStyle(fontSize: 8);
  const pw.TextStyle boldBody = pw.TextStyle(
    fontSize: 8,
    fontWeight: pw.FontWeight.bold,
  );
  const pw.TextStyle bigBold = pw.TextStyle(
    fontSize: 11,
    fontWeight: pw.FontWeight.bold,
  );

  doc.addPage(
    pw.Page(
      pageFormat: fmt,
      theme: theme,
      build: (pw.Context _) => pw.Column(
        mainAxisSize: pw.MainAxisSize.min,
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: <pw.Widget>[
          pw.Text(
            layout.companyName,
            style: bigBold,
            textAlign: pw.TextAlign.center,
          ),
          if (layout.companyAddress.isNotEmpty)
            pw.Text(
              layout.companyAddress,
              style: body,
              textAlign: pw.TextAlign.center,
            ),
          if (layout.companyPhone.isNotEmpty)
            pw.Text(
              '${s['phone']}: ${layout.companyPhone}',
              style: body,
              textAlign: pw.TextAlign.center,
            ),
          if (layout.companyGstin.isNotEmpty)
            pw.Text(
              '${s['gstin']}: ${layout.companyGstin}',
              style: body,
              textAlign: pw.TextAlign.center,
            ),
          if (layout.isCancelled)
            pw.Padding(
              padding: const pw.EdgeInsets.only(top: 4),
              child: pw.Text(
                '*** ${s['cancelled']} ***',
                style: bigBold,
                textAlign: pw.TextAlign.center,
              ),
            ),
          _dashedLine(),
          _kvRow(s['invoiceNo'], layout.invoiceNo, boldBody, body),
          _kvRow(s['date'], layout.dateDisplay, body, body),
          if (layout.customerName != null && layout.customerName!.isNotEmpty)
            _kvRow(s['billTo'], layout.customerName!, body, body),
          _dashedLine(),
          for (final ReceiptItemLayout item in layout.items) ...<pw.Widget>[
            pw.Text(item.name, style: body),
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 3),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: <pw.Widget>[
                  pw.Text(
                    '${item.qtyText} x ${formatRupees(item.rate)}',
                    style: body,
                  ),
                  pw.Text(formatRupees(item.amount), style: body),
                ],
              ),
            ),
          ],
          _dashedLine(),
          _kvRow(s['taxableValue'], formatRupees(layout.taxable), body, body),
          if (layout.isInterState)
            _kvRow(s['igst'], formatRupees(layout.igst), body, body)
          else ...<pw.Widget>[
            _kvRow(s['cgst'], formatRupees(layout.cgst), body, body),
            _kvRow(s['sgst'], formatRupees(layout.sgst), body, body),
          ],
          if (layout.showRoundOff)
            _kvRow(s['roundOff'], formatRupees(layout.roundOff), body, body),
          pw.SizedBox(height: 3),
          _kvRow(s['total'], formatRupees(layout.total), bigBold, bigBold),
          pw.SizedBox(height: 2),
          _kvRow(s['paymentMode'], layout.paymentMode, body, body),
          if (layout.footerText.isNotEmpty) ...<pw.Widget>[
            _dashedLine(),
            pw.Text(
              layout.footerText,
              style: body,
              textAlign: pw.TextAlign.center,
            ),
          ],
          pw.SizedBox(height: 6),
          pw.Center(
            child: pw.BarcodeWidget(
              barcode: pw.Barcode.code128(),
              data: layout.invoiceNo,
              height: 28,
              drawText: true,
              textStyle: const pw.TextStyle(fontSize: 7),
            ),
          ),
          pw.SizedBox(height: 24),
        ],
      ),
    ),
  );

  return doc.save();
}

pw.Widget _dashedLine() => pw.Divider(
  color: PdfColors.grey700,
  borderStyle: pw.BorderStyle.dashed,
  thickness: 0.6,
  height: 8,
);

pw.Widget _kvRow(
  String left,
  String right,
  pw.TextStyle leftStyle,
  pw.TextStyle rightStyle,
) => pw.Padding(
  padding: const pw.EdgeInsets.only(bottom: 1.5),
  child: pw.Row(
    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
    children: <pw.Widget>[
      pw.Text(left, style: leftStyle),
      pw.Text(right, style: rightStyle),
    ],
  ),
);
