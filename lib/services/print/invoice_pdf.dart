import 'dart:math' as math;
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/pdf/print_strings.dart';
import '../../core/utils/money.dart';
import 'invoice_layout.dart';
import 'invoice_pdf_sections.dart';
import 'invoice_pdf_totals.dart';

/// Builds an A4 portrait GST tax invoice PDF from a stored [InvoiceLayout].
Future<Uint8List> buildInvoiceA4Pdf(
  InvoiceLayout layout,
  pw.ThemeData theme, {
  Uint8List? logoBytes,
}) async {
  final pw.Document doc = pw.Document(theme: theme);
  final pw.ImageProvider? logo = tryDecodeInvoiceLogo(logoBytes);
  final PrintStrings s = layout.strings;

  final pw.PageTheme pageTheme = pw.PageTheme(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(28),
    theme: theme,
    buildBackground: layout.isCancelled
        ? (pw.Context _) => pw.Watermark.text(
            s['cancelled'],
            angle: math.pi / 4,
            style: const pw.TextStyle(
              color: PdfColors.grey300,
              fontSize: 64,
              fontWeight: pw.FontWeight.bold,
            ),
          )
        : null,
  );

  doc.addPage(
    pw.MultiPage(
      pageTheme: pageTheme,
      maxPages: 100,
      header: (pw.Context _) => buildInvoiceHeader(layout, logo),
      footer: (pw.Context ctx) => pw.Container(
        padding: const pw.EdgeInsets.only(top: 6),
        decoration: const pw.BoxDecoration(
          border: pw.Border(top: pw.BorderSide(color: PdfColors.grey400)),
        ),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: <pw.Widget>[
            pw.Text(
              layout.invoiceNo,
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
            ),
            pw.Text(
              '${s['page']} ${ctx.pageNumber} ${s['of']} ${ctx.pagesCount}',
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
            ),
          ],
        ),
      ),
      build: (pw.Context _) => <pw.Widget>[
        buildInvoiceMetaAndBillTo(layout),
        pw.SizedBox(height: 10),
        buildInvoiceItemsTable(layout),
        pw.SizedBox(height: 12),
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: <pw.Widget>[
            pw.Expanded(
              flex: 5,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: <pw.Widget>[
                  buildInvoiceTaxSummaryTable(layout),
                  pw.SizedBox(height: 10),
                  pw.Text(
                    '${s['amountInWords']}:',
                    style: const pw.TextStyle(
                      fontSize: 8.5,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 2),
                  pw.Text(
                    layout.amountInWordsText,
                    style: const pw.TextStyle(fontSize: 9),
                  ),
                ],
              ),
            ),
            pw.SizedBox(width: 16),
            pw.Expanded(flex: 4, child: buildInvoiceTotalsBlock(layout)),
          ],
        ),
        pw.SizedBox(height: 18),
        buildInvoiceFooterBlock(layout),
      ],
    ),
  );

  return doc.save();
}

/// Builds the repeating items table header row (`repeat: true`).
pw.TableRow buildInvoiceItemsHeaderRow(InvoiceLayout layout) {
  final PrintStrings s = layout.strings;
  final bool showDiscount = layout.hasAnyDiscount;
  const pw.TextStyle headerStyle = pw.TextStyle(
    fontSize: 8.5,
    fontWeight: pw.FontWeight.bold,
  );
  final List<(String label, pw.TextAlign align)> cols =
      <(String, pw.TextAlign)>[
        (s['no'], pw.TextAlign.right),
        (s['description'], pw.TextAlign.left),
        (s['hsn'], pw.TextAlign.left),
        (s['qty'], pw.TextAlign.right),
        (s['rate'], pw.TextAlign.right),
        if (showDiscount) (s['discount'], pw.TextAlign.right),
        (s['taxable'], pw.TextAlign.right),
        (s['taxPercent'], pw.TextAlign.right),
        (s['amount'], pw.TextAlign.right),
      ];

  return pw.TableRow(
    repeat: true,
    decoration: const pw.BoxDecoration(color: PdfColors.grey200),
    children: <pw.Widget>[
      for (final (String label, pw.TextAlign align) in cols)
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 5),
          child: pw.Text(label, style: headerStyle, textAlign: align),
        ),
    ],
  );
}

/// Builds the line-items table with exact column flex ratios and repeating header.
pw.Table buildInvoiceItemsTable(InvoiceLayout layout) {
  final bool showDiscount = layout.hasAnyDiscount;
  final List<double> flexes = <double>[
    0.5,
    3.2,
    1.0,
    1.0,
    1.2,
    if (showDiscount) 1.0,
    1.3,
    0.8,
    1.4,
  ];
  final Map<int, pw.TableColumnWidth> widths = <int, pw.TableColumnWidth>{
    for (int i = 0; i < flexes.length; i++) i: pw.FlexColumnWidth(flexes[i]),
  };

  const pw.EdgeInsets pad = pw.EdgeInsets.symmetric(horizontal: 4, vertical: 4);
  const pw.TextStyle cellStyle = pw.TextStyle(fontSize: 8.5);
  const pw.BoxDecoration oddDeco = pw.BoxDecoration(color: PdfColors.grey50);

  return pw.Table(
    border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
    columnWidths: widths,
    defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
    children: <pw.TableRow>[
      buildInvoiceItemsHeaderRow(layout),
      for (int i = 0; i < layout.lines.length; i++)
        _buildLineRow(
          layout.lines[i],
          showDiscount,
          pad,
          cellStyle,
          i.isOdd ? oddDeco : null,
        ),
    ],
  );
}

pw.TableRow _buildLineRow(
  InvoiceLineLayout line,
  bool showDiscount,
  pw.EdgeInsets pad,
  pw.TextStyle style,
  pw.BoxDecoration? decoration,
) {
  final List<(String text, pw.TextAlign align)> cells =
      <(String, pw.TextAlign)>[
        ('${line.no}', pw.TextAlign.right),
        (line.description, pw.TextAlign.left),
        (line.hsn, pw.TextAlign.left),
        (line.qtyText, pw.TextAlign.right),
        (formatRupees(line.rate), pw.TextAlign.right),
        if (showDiscount) (formatRupees(line.discount), pw.TextAlign.right),
        (formatRupees(line.taxable), pw.TextAlign.right),
        (line.taxPercentText, pw.TextAlign.right),
        (formatRupees(line.amount), pw.TextAlign.right),
      ];

  return pw.TableRow(
    decoration: decoration,
    children: <pw.Widget>[
      for (final (String text, pw.TextAlign align) in cells)
        pw.Padding(
          padding: pad,
          child: pw.Text(text, style: style, textAlign: align),
        ),
    ],
  );
}
