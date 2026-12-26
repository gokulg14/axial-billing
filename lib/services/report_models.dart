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

const List<ReportColumn> kSalesRegisterColumns = <ReportColumn>[
  ReportColumn(header: 'Date', headerKey: 'reportsColDate', type: ColType.date),
  ReportColumn(
    header: 'Invoice no',
    headerKey: 'reportsColInvoiceNo',
    type: ColType.text,
  ),
  ReportColumn(
    header: 'Customer',
    headerKey: 'reportsColCustomer',
    type: ColType.text,
  ),
  ReportColumn(
    header: 'GSTIN',
    headerKey: 'reportsColGstin',
    type: ColType.text,
  ),
  ReportColumn(
    header: 'Taxable',
    headerKey: 'reportsColTaxable',
    type: ColType.money,
  ),
  ReportColumn(
    header: 'CGST',
    headerKey: 'reportsColCgst',
    type: ColType.money,
  ),
  ReportColumn(
    header: 'SGST',
    headerKey: 'reportsColSgst',
    type: ColType.money,
  ),
  ReportColumn(
    header: 'IGST',
    headerKey: 'reportsColIgst',
    type: ColType.money,
  ),
  ReportColumn(
    header: 'Total',
    headerKey: 'reportsColTotal',
    type: ColType.money,
  ),
];

const List<ReportColumn> kPurchaseRegisterColumns = <ReportColumn>[
  ReportColumn(header: 'Date', headerKey: 'reportsColDate', type: ColType.date),
  ReportColumn(
    header: 'Entry no',
    headerKey: 'reportsColEntryNo',
    type: ColType.text,
  ),
  ReportColumn(
    header: 'Supplier',
    headerKey: 'reportsColSupplier',
    type: ColType.text,
  ),
  ReportColumn(
    header: 'Supplier invoice no',
    headerKey: 'reportsColSupplierInvNo',
    type: ColType.text,
  ),
  ReportColumn(
    header: 'GSTIN',
    headerKey: 'reportsColGstin',
    type: ColType.text,
  ),
  ReportColumn(
    header: 'Taxable',
    headerKey: 'reportsColTaxable',
    type: ColType.money,
  ),
  ReportColumn(
    header: 'CGST',
    headerKey: 'reportsColCgst',
    type: ColType.money,
  ),
  ReportColumn(
    header: 'SGST',
    headerKey: 'reportsColSgst',
    type: ColType.money,
  ),
  ReportColumn(
    header: 'IGST',
    headerKey: 'reportsColIgst',
    type: ColType.money,
  ),
  ReportColumn(
    header: 'Total',
    headerKey: 'reportsColTotal',
    type: ColType.money,
  ),
];

const List<ReportColumn> kGstSummaryColumns = <ReportColumn>[
  ReportColumn(header: 'Head', headerKey: 'reportsColHead', type: ColType.text),
  ReportColumn(
    header: 'Output tax',
    headerKey: 'reportsColOutputTax',
    type: ColType.money,
  ),
  ReportColumn(
    header: 'Input tax',
    headerKey: 'reportsColInputTax',
    type: ColType.money,
  ),
  ReportColumn(header: 'Net', headerKey: 'reportsColNet', type: ColType.money),
];

const List<ReportColumn> kHsnSummaryColumns = <ReportColumn>[
  ReportColumn(header: 'HSN', headerKey: 'reportsColHsn', type: ColType.text),
  ReportColumn(
    header: 'Items',
    headerKey: 'reportsColItems',
    type: ColType.text,
  ),
  ReportColumn(header: 'Unit', headerKey: 'reportsColUnit', type: ColType.text),
  ReportColumn(
    header: 'Total qty',
    headerKey: 'reportsColTotalQty',
    type: ColType.qty,
  ),
  ReportColumn(
    header: 'Tax rate',
    headerKey: 'reportsColTaxRate',
    type: ColType.percent,
  ),
  ReportColumn(
    header: 'Taxable',
    headerKey: 'reportsColTaxable',
    type: ColType.money,
  ),
  ReportColumn(
    header: 'CGST',
    headerKey: 'reportsColCgst',
    type: ColType.money,
  ),
  ReportColumn(
    header: 'SGST',
    headerKey: 'reportsColSgst',
    type: ColType.money,
  ),
  ReportColumn(
    header: 'IGST',
    headerKey: 'reportsColIgst',
    type: ColType.money,
  ),
  ReportColumn(
    header: 'Total tax',
    headerKey: 'reportsColTotalTax',
    type: ColType.money,
  ),
];
