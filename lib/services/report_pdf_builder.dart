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
  final Map<int, pw.AlignmentGeometry> alignments = <int, pw.AlignmentGeometry>{
    for (int i = 0; i < cols.length; i++)
      i: _isNumericCol(cols[i].type)
          ? pw.Alignment.centerRight
          : pw.Alignment.centerLeft,
  };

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

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
      margin: const pw.EdgeInsets.all(24),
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
        pw.TableHelper.fromTextArray(
          context: ctx,
          headers: cols.map((ReportColumn c) => c.header).toList(),
          data: rowsData,
          cellAlignments: alignments,
          headerAlignments: alignments,
          headerStyle: headerStyle,
          cellStyle: cellStyle,
          headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
          oddRowDecoration: const pw.BoxDecoration(color: PdfColors.grey50),
          border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
          cellPadding: const pw.EdgeInsets.symmetric(
            horizontal: 5,
            vertical: 4,
          ),
          textStyleBuilder: (int col, dynamic data, int rowNum) {
            if (totalsRowIndex != null && rowNum == totalsRowIndex) {
              return totalStyle;
            }
            return cellStyle;
          },
          cellDecoration: (int col, dynamic data, int rowNum) {
            if (totalsRowIndex != null && rowNum == totalsRowIndex) {
              return const pw.BoxDecoration(color: PdfColors.grey200);
            }
            return const pw.BoxDecoration();
          },
        ),
      ],
    ),
  );

  return doc.save();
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
