import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Builds a one-page sample PDF for test-printing (`a4`, `receipt`, or `label`).
Future<({Uint8List bytes, PdfPageFormat format})> buildTestSamplePdf(
  String kind,
  pw.ThemeData theme, {
  int receiptWidthMm = 80,
}) async {
  final pw.Document doc = pw.Document(theme: theme);
  switch (kind) {
    case 'a4':
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(28),
          build: (pw.Context _) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: <pw.Widget>[
              pw.Text(
                'AXIAL Billing - A4 Printer Test',
                style: const pw.TextStyle(
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 10),
              pw.Text(
                'If you can read this text clearly with borders inside the page, your A4 printer margins are configured properly.',
                style: const pw.TextStyle(fontSize: 10),
              ),
              pw.SizedBox(height: 16),
              pw.Container(
                width: double.infinity,
                height: 60,
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.black, width: 1),
                ),
                alignment: pw.Alignment.center,
                child: pw.Text('A4 Margin Check'),
              ),
            ],
          ),
        ),
      );
      return (bytes: await doc.save(), format: PdfPageFormat.a4);
    case 'receipt':
      final PdfPageFormat fmt = receiptWidthMm == 58
          ? PdfPageFormat.roll57
          : PdfPageFormat.roll80;
      const double margin = 3 * PdfPageFormat.mm;
      doc.addPage(
        pw.Page(
          pageFormat: fmt.copyWith(
            marginLeft: margin,
            marginRight: margin,
            marginTop: margin,
            marginBottom: margin,
          ),
          build: (pw.Context _) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: <pw.Widget>[
              pw.Text(
                'AXIAL RECEIPT TEST',
                style: const pw.TextStyle(
                  fontSize: 11,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                '--------------------------------',
                style: const pw.TextStyle(fontSize: 8),
              ),
              pw.Text(
                'Width: $receiptWidthMm mm thermal paper',
                style: const pw.TextStyle(fontSize: 8),
              ),
              pw.BarcodeWidget(
                barcode: pw.Barcode.code128(),
                data: 'AXIAL-TEST',
                height: 28,
                drawText: true,
              ),
              pw.SizedBox(height: 24),
            ],
          ),
        ),
      );
      return (bytes: await doc.save(), format: fmt);
    case 'label':
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(24),
          build: (pw.Context _) => pw.Container(
            width: 70 * PdfPageFormat.mm,
            height: 37 * PdfPageFormat.mm,
            padding: const pw.EdgeInsets.all(6),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey600, width: 0.5),
            ),
            child: pw.Column(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: <pw.Widget>[
                pw.Text(
                  'Sample Product',
                  style: const pw.TextStyle(fontSize: 8),
                ),
                pw.BarcodeWidget(
                  barcode: pw.Barcode.code128(),
                  data: 'AX00000001',
                  height: 30,
                  drawText: true,
                  textStyle: const pw.TextStyle(fontSize: 7),
                ),
                pw.Text(
                  'Rs. 100.00',
                  style: const pw.TextStyle(
                    fontSize: 9,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      return (bytes: await doc.save(), format: PdfPageFormat.a4);
    default:
      throw ArgumentError.value(kind, 'kind', 'Must be a4, receipt, or label.');
  }
}
