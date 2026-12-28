import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/utils/dates.dart';
import '../core/utils/money.dart';
import '../core/utils/qty.dart';
import '../data/database.dart';
import 'report_models.dart';

/// Renders [table] as an A4 landscape PDF with repeating headers, right-aligned numbers,
/// a bold totals row, and `Page x of y` footers.
Future<Uint8List> buildReportPdf(
  ReportTable table,
  CompanyRow? company,
  String from,
  String to,
  pw.ThemeData theme,
) async {
  final pw.Document doc = pw.Document(theme: theme);
  final List<ReportColumn> cols = table.columns;

  final List<List<String>> rowsData = <List<String>>[
    for (final List<Object?> row in table.rows)
      <String>[
        for (int i = 0; i < cols.length; i++)
          _formatPdfCell(i < row.length ? row[i] : null, cols[i].type),
      ],
    if (table.totals != null)
      <String>[
        for (int i = 0; i < cols.length; i++)
          _formatPdfCell(
            i < table.totals!.length ? table.totals![i] : null,
            cols[i].type,
          ),
      ],
  ];

  final int? totalsRowIndex = table.totals != null
      ? table.rows.length + 1
      : null;
  const pw.TextStyle headerStyle = pw.TextStyle(
    fontSize: 9,
    fontWeight: pw.FontWeight.bold,
  );
  const pw.TextStyle cellStyle = pw.TextStyle(fontSize: 8.5);
  const pw.TextStyle totalStyle = pw.TextStyle(
    fontSize: 9,
    fontWeight: pw.FontWeight.bold,
  );

  final Map<int, pw.TableColumnWidth> colWidths = <int, pw.TableColumnWidth>{
    for (int i = 0; i < cols.length; i++)
      i: pw.FlexColumnWidth(_colFlex(cols[i])),
  };
  final List<pw.TextAlign> textAligns = <pw.TextAlign>[
    for (final ReportColumn col in cols)
      _isNumericCol(col.type) ? pw.TextAlign.right : pw.TextAlign.left,
  ];
  const pw.EdgeInsets cellPad = pw.EdgeInsets.symmetric(
    horizontal: 5,
    vertical: 4,
  );
  final List<pw.TableRow> tableRows = _buildTableRows(
    cols: cols,
    rowsData: rowsData,
    totalsRowIndex: totalsRowIndex,
    textAligns: textAligns,
    cellPad: cellPad,
    headerStyle: headerStyle,
    cellStyle: cellStyle,
    totalStyle: totalStyle,
  );

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
      margin: const pw.EdgeInsets.all(24),
      maxPages: 500,
      header: (pw.Context ctx) => _buildPageHeader(table, company, from, to),
      footer: (pw.Context ctx) => pw.Container(
        padding: const pw.EdgeInsets.only(top: 6),
        decoration: const pw.BoxDecoration(
          border: pw.Border(top: pw.BorderSide(color: PdfColors.grey400)),
        ),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: <pw.Widget>[
            pw.Text(table.title, style: const pw.TextStyle(fontSize: 8)),
            pw.Text(
              'Page ${ctx.pageNumber} of ${ctx.pagesCount}',
              style: const pw.TextStyle(fontSize: 8),
            ),
          ],
        ),
      ),
      build: (pw.Context ctx) => <pw.Widget>[
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
          columnWidths: colWidths,
          defaultColumnWidth: const pw.FlexColumnWidth(1.0),
          defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
          children: tableRows,
        ),
      ],
    ),
  );

  return doc.save();
}

/// Builds the repeating header row used at the top of every report PDF page.
pw.TableRow buildReportPdfHeaderRow(
  List<ReportColumn> cols, {
  pw.EdgeInsets cellPad = const pw.EdgeInsets.symmetric(
    horizontal: 5,
    vertical: 4,
  ),
  pw.TextStyle headerStyle = const pw.TextStyle(
    fontSize: 9,
    fontWeight: pw.FontWeight.bold,
  ),
}) {
  const pw.BoxDecoration headerDeco = pw.BoxDecoration(
    color: PdfColors.grey200,
  );
  return pw.TableRow(
    repeat: true,
    decoration: headerDeco,
    children: <pw.Widget>[
      for (final ReportColumn col in cols)
        pw.Padding(
          padding: cellPad,
          child: pw.Text(
            col.header,
            style: headerStyle,
            textAlign: _isNumericCol(col.type)
                ? pw.TextAlign.right
                : pw.TextAlign.left,
          ),
        ),
    ],
  );
}

List<pw.TableRow> _buildTableRows({
  required List<ReportColumn> cols,
  required List<List<String>> rowsData,
  required int? totalsRowIndex,
  required List<pw.TextAlign> textAligns,
  required pw.EdgeInsets cellPad,
  required pw.TextStyle headerStyle,
  required pw.TextStyle cellStyle,
  required pw.TextStyle totalStyle,
}) {
  const pw.BoxDecoration headerDeco = pw.BoxDecoration(
    color: PdfColors.grey200,
  );
  const pw.BoxDecoration oddDeco = pw.BoxDecoration(color: PdfColors.grey50);
  final List<pw.TableRow> result = <pw.TableRow>[
    buildReportPdfHeaderRow(cols, cellPad: cellPad, headerStyle: headerStyle),
  ];
  for (int r = 0; r < rowsData.length; r++) {
    final int rowNum = r + 1;
    final bool isTotal = totalsRowIndex != null && rowNum == totalsRowIndex;
    final pw.TextStyle style = isTotal ? totalStyle : cellStyle;
    final pw.BoxDecoration? deco = isTotal
        ? headerDeco
        : (r.isOdd ? oddDeco : null);
    final List<String> row = rowsData[r];
    result.add(
      pw.TableRow(
        decoration: deco,
        children: <pw.Widget>[
          for (int c = 0; c < cols.length; c++)
            pw.Padding(
              padding: cellPad,
              child: pw.Text(row[c], style: style, textAlign: textAligns[c]),
            ),
        ],
      ),
    );
  }
  return result;
}

pw.Widget _buildPageHeader(
  ReportTable table,
  CompanyRow? company,
  String from,
  String to,
) {
  final String companyName = company?.name ?? 'AXIAL';
  final String address = company?.address ?? '';
  final String gstin = company?.gstin ?? '';
  return pw.Container(
    margin: const pw.EdgeInsets.only(bottom: 10),
    padding: const pw.EdgeInsets.only(bottom: 6),
    decoration: const pw.BoxDecoration(
      border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey500)),
    ),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: <pw.Widget>[
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: <pw.Widget>[
            pw.Text(
              companyName,
              style: const pw.TextStyle(
                fontSize: 13,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            if (address.isNotEmpty)
              pw.Text(address, style: const pw.TextStyle(fontSize: 8.5)),
            if (gstin.isNotEmpty)
              pw.Text(
                'GSTIN: $gstin',
                style: const pw.TextStyle(fontSize: 8.5),
              ),
          ],
        ),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: <pw.Widget>[
            pw.Text(
              table.title,
              style: const pw.TextStyle(
                fontSize: 12,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.Text(
              '${displayDate(from)} to ${displayDate(to)}',
              style: const pw.TextStyle(fontSize: 9),
            ),
          ],
        ),
      ],
    ),
  );
}

bool _isNumericCol(ColType type) =>
    type == ColType.money ||
    type == ColType.qty ||
    type == ColType.integer ||
    type == ColType.percent;

double _colFlex(ReportColumn col) {
  switch (col.type) {
    case ColType.date:
      return 1.05;
    case ColType.money:
      return 1.25;
    case ColType.qty:
      return 0.95;
    case ColType.integer:
      return 0.8;
    case ColType.percent:
      return 0.85;
    case ColType.text:
      return 1.6;
  }
}

String _formatPdfCell(Object? value, ColType type) {
  if (value == null) {
    return '';
  }
  switch (type) {
    case ColType.text:
      return value.toString();
    case ColType.date:
      final String s = value.toString();
      return s.isEmpty || s == 'Total' ? s : displayDate(s);
    case ColType.money:
      return value is int ? formatRupees(value) : value.toString();
    case ColType.qty:
      return value is int ? formatQty(value) : value.toString();
    case ColType.integer:
      return value.toString();
    case ColType.percent:
      return value is int ? _formatPlainPercent(value) : value.toString();
  }
}

String _formatPlainPercent(int percentX100) {
  final String sign = percentX100 < 0 ? '-' : '';
  final int absVal = percentX100.abs();
  final int whole = absVal ~/ 100;
  final String frac = (absVal % 100).toString().padLeft(2, '0');
  return '$sign$whole.$frac%';
}
