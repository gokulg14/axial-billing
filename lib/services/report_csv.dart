import '../core/utils/csv_writer.dart';
import '../core/utils/money.dart';
import '../core/utils/qty.dart';
import 'report_models.dart';

/// Builds a UTF-8-BOM + CRLF CSV string for [table] using plain numbers and ISO dates.
String buildReportCsv(ReportTable table) {
  final List<ReportColumn> cols = table.columns;
  final List<List<String>> allRows = <List<String>>[
    cols.map((ReportColumn c) => c.header).toList(),
    for (final List<Object?> row in table.rows)
      <String>[
        for (int i = 0; i < cols.length; i++)
          _formatCsvCell(i < row.length ? row[i] : null, cols[i].type),
      ],
    if (table.totals != null)
      <String>[
        for (int i = 0; i < cols.length; i++)
          _formatCsvCell(
            i < table.totals!.length ? table.totals![i] : null,
            cols[i].type,
          ),
      ],
  ];
  return const CsvWriter().build(allRows);
}

String _formatCsvCell(Object? value, ColType type) {
  if (value == null) {
    return '';
  }
  switch (type) {
    case ColType.text:
    case ColType.date:
      return value.toString();
    case ColType.money:
      return value is int ? paiseToPlain(value) : value.toString();
    case ColType.qty:
      return value is int ? qtyToPlain(value) : value.toString();
    case ColType.integer:
      return value.toString();
    case ColType.percent:
      return value is int ? _formatCsvPercent(value) : value.toString();
  }
}

String _formatCsvPercent(int percentX100) {
  final String sign = percentX100 < 0 ? '-' : '';
  final int absVal = percentX100.abs();
  final int whole = absVal ~/ 100;
  final String frac = (absVal % 100).toString().padLeft(2, '0');
  return '$sign$whole.$frac';
}
