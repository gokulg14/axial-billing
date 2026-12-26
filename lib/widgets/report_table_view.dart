import 'package:flutter/material.dart';

import '../core/l10n/app_localizations.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/dates.dart';
import '../core/utils/money.dart';
import '../core/utils/qty.dart';
import '../services/report_models.dart';
import '../services/tax_rate_service.dart';

/// Fixed-header, scrollable, horizontally adaptable report table with pinned bold totals.
class ReportTableView extends StatelessWidget {
  const ReportTableView(this.table, {super.key});

  final ReportTable table;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final List<double> widths = _columnWidths(table.columns);
    final double minWidth =
        widths.fold<double>(0, (double s, double w) => s + w) + 20;

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(8),
      ),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double contentWidth = constraints.maxWidth > minWidth
              ? constraints.maxWidth
              : minWidth;
          final double extra = contentWidth - minWidth;
          final List<double> resolvedWidths = _distributeExtraWidth(
            table.columns,
            widths,
            extra,
          );
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: contentWidth,
              height: constraints.maxHeight,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _buildHeaderRow(context, l10n, colors, resolvedWidths),
                  const Divider(height: 1),
                  Expanded(
                    child: table.rows.isEmpty
                        ? Center(
                            child: Text(
                              l10n.reportsEmptyState,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          )
                        : ListView.builder(
                            itemExtent: 36,
                            itemCount: table.rows.length,
                            itemBuilder: (BuildContext context, int i) =>
                                _buildDataRow(
                                  context,
                                  colors,
                                  table.rows[i],
                                  resolvedWidths,
                                  isOdd: i.isOdd,
                                  isTotals: false,
                                ),
                          ),
                  ),
                  if (table.totals != null) ...<Widget>[
                    const Divider(height: 1),
                    _buildDataRow(
                      context,
                      colors,
                      table.totals!,
                      resolvedWidths,
                      isOdd: false,
                      isTotals: true,
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeaderRow(
    BuildContext context,
    AppLocalizations l10n,
    ColorScheme colors,
    List<double> widths,
  ) {
    final TextStyle style =
        (Theme.of(context).textTheme.bodySmall ?? const TextStyle(fontSize: 13))
            .copyWith(fontWeight: FontWeight.w600);
    return Container(
      height: 38,
      color: colors.surfaceContainerHighest.withValues(alpha: 0.5),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Row(
        children: List<Widget>.generate(table.columns.length, (int i) {
          final ReportColumn col = table.columns[i];
          return SizedBox(
            width: widths[i],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                reportHeaderLabel(l10n, col),
                textAlign: _isNumeric(col.type)
                    ? TextAlign.right
                    : TextAlign.left,
                overflow: TextOverflow.ellipsis,
                style: style,
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildDataRow(
    BuildContext context,
    ColorScheme colors,
    List<Object?> row,
    List<double> widths, {
    required bool isOdd,
    required bool isTotals,
  }) {
    final TextStyle base =
        Theme.of(context).textTheme.bodySmall ?? const TextStyle(fontSize: 13);
    final Color? bg = isTotals
        ? colors.surfaceContainerHighest.withValues(alpha: 0.45)
        : (isOdd
              ? colors.surfaceContainerHighest.withValues(alpha: 0.2)
              : null);

    return Container(
      height: 36,
      color: bg,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Row(
        children: List<Widget>.generate(table.columns.length, (int i) {
          final ReportColumn col = table.columns[i];
          final Object? val = i < row.length ? row[i] : null;
          final bool numeric = _isNumeric(col.type);
          final TextStyle cellStyle =
              (numeric ? AppTheme.amountTextStyle : base).copyWith(
                fontSize: 13,
                fontWeight: isTotals ? FontWeight.w700 : null,
              );
          return SizedBox(
            width: widths[i],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                _formatCell(val, col.type),
                textAlign: numeric ? TextAlign.right : TextAlign.left,
                overflow: TextOverflow.ellipsis,
                style: cellStyle,
              ),
            ),
          );
        }),
      ),
    );
  }

  List<double> _columnWidths(List<ReportColumn> cols) {
    return cols.map((ReportColumn c) {
      if (c.headerKey == 'reportsColItems') return 220.0;
      if (c.headerKey == 'reportsColCustomer' ||
          c.headerKey == 'reportsColSupplier') {
        return 170.0;
      }
      if (c.headerKey == 'reportsColGstin') return 145.0;
      switch (c.type) {
        case ColType.date:
          return 104.0;
        case ColType.money:
          return 112.0;
        case ColType.qty:
        case ColType.integer:
        case ColType.percent:
          return 96.0;
        case ColType.text:
          return 145.0;
      }
    }).toList();
  }

  List<double> _distributeExtraWidth(
    List<ReportColumn> cols,
    List<double> base,
    double extra,
  ) {
    if (extra <= 0 || cols.isEmpty) return base;
    final double perCol = extra / cols.length;
    return base.map((double w) => w + perCol).toList();
  }

  bool _isNumeric(ColType t) =>
      t == ColType.money ||
      t == ColType.qty ||
      t == ColType.integer ||
      t == ColType.percent;

  String _formatCell(Object? value, ColType type) {
    if (value == null) return '';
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
        return value is int ? formatTaxPercent(value) : value.toString();
    }
  }
}

/// Resolves localized display text for a [ReportColumn] via its `headerKey`.
String reportHeaderLabel(AppLocalizations l10n, ReportColumn col) {
  switch (col.headerKey) {
    case 'reportsColDate':
      return l10n.reportsColDate;
    case 'reportsColInvoiceNo':
      return l10n.reportsColInvoiceNo;
    case 'reportsColEntryNo':
      return l10n.reportsColEntryNo;
    case 'reportsColCustomer':
      return l10n.reportsColCustomer;
    case 'reportsColSupplier':
      return l10n.reportsColSupplier;
    case 'reportsColSupplierInvNo':
      return l10n.reportsColSupplierInvNo;
    case 'reportsColGstin':
      return l10n.reportsColGstin;
    case 'reportsColTaxable':
      return l10n.reportsColTaxable;
    case 'reportsColCgst':
      return l10n.reportsColCgst;
    case 'reportsColSgst':
      return l10n.reportsColSgst;
    case 'reportsColIgst':
      return l10n.reportsColIgst;
    case 'reportsColTotal':
      return l10n.reportsColTotal;
    case 'reportsColHead':
      return l10n.reportsColHead;
    case 'reportsColOutputTax':
      return l10n.reportsColOutputTax;
    case 'reportsColInputTax':
      return l10n.reportsColInputTax;
    case 'reportsColNet':
      return l10n.reportsColNet;
    case 'reportsColHsn':
      return l10n.reportsColHsn;
    case 'reportsColItems':
      return l10n.reportsColItems;
    case 'reportsColUnit':
      return l10n.reportsColUnit;
    case 'reportsColTotalQty':
      return l10n.reportsColTotalQty;
    case 'reportsColTaxRate':
      return l10n.reportsColTaxRate;
    case 'reportsColTotalTax':
      return l10n.reportsColTotalTax;
    default:
      return col.header;
  }
}
