/// Supported cell formatting types inside a [ReportTable].
enum ColType { text, date, money, qty, integer, percent }

/// Definition of a single column inside a [ReportTable].
class ReportColumn {
  const ReportColumn({
    required this.header,
    required this.headerKey,
    required this.type,
  });

  final String header;
  final String headerKey;
  final ColType type;
}

/// Tabular output of a report query ready for screen rendering, PDF, or CSV export.
class ReportTable {
  const ReportTable({
    required this.id,
    required this.title,
    required this.titleKey,
    required this.columns,
    required this.rows,
    this.totals,
  });

  final String id;
  final String title;
  final String titleKey;
  final List<ReportColumn> columns;
  final List<List<Object?>> rows;
  final List<Object?>? totals;
}
