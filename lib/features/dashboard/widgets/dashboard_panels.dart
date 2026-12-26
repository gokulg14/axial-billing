import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/qty.dart';
import '../../../data/database.dart';
import '../../../services/dashboard_models.dart';

/// 7-day sales bar chart (`fl_chart`) displaying `DD/MM` labels and rupee tooltips.
class DashboardSalesChartCard extends StatelessWidget {
  const DashboardSalesChartCard({required this.days, super.key});

  final List<DayTotal> days;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final int maxPaise = days.fold<int>(
      0,
      (int cur, DayTotal d) => d.total > cur ? d.total : cur,
    );
    final double maxRupees = maxPaise <= 0 ? 100.0 : (maxPaise / 100.0) * 1.2;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              l10n.dashboardLast7Days,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 240,
              child: BarChart(
                BarChartData(
                  minY: 0,
                  maxY: maxRupees,
                  alignment: BarChartAlignment.spaceAround,
                  borderData: FlBorderData(show: false),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (_) =>
                        FlLine(color: colors.outlineVariant, strokeWidth: 0.7),
                  ),
                  barTouchData: BarTouchData(
                    enabled: true,
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (_) => colors.inverseSurface,
                      getTooltipItem:
                          (
                            BarChartGroupData group,
                            int groupIndex,
                            BarChartRodData rod,
                            int rodIndex,
                          ) {
                            if (groupIndex < 0 || groupIndex >= days.length) {
                              return null;
                            }
                            final DayTotal day = days[groupIndex];
                            return BarTooltipItem(
                              '${displayDate(day.date)}\n₹${formatRupees(day.total)}',
                              TextStyle(
                                color: colors.onInverseSurface,
                                fontWeight: FontWeight.w600,
                              ),
                            );
                          },
                    ),
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(),
                    rightTitles: const AxisTitles(),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 56,
                        getTitlesWidget: (double value, TitleMeta meta) =>
                            SideTitleWidget(
                              meta: meta,
                              child: Text(
                                value.round().toString(),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 28,
                        getTitlesWidget: (double value, TitleMeta meta) {
                          final int idx = value.toInt();
                          if (idx < 0 || idx >= days.length) {
                            return const SizedBox.shrink();
                          }
                          final String ddMm = displayDate(days[idx].date)
                              .substring(0, 5);
                          return SideTitleWidget(
                            meta: meta,
                            child: Text(
                              ddMm,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  barGroups: List<BarChartGroupData>.generate(days.length, (
                    int i,
                  ) {
                    return BarChartGroupData(
                      x: i,
                      barRods: <BarChartRodData>[
                        BarChartRodData(
                          toY: days[i].total / 100.0,
                          color: colors.primary,
                          width: 24,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4),
                          ),
                        ),
                      ],
                    );
                  }),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Top 5 items card (month by revenue). Hidden for roles without profit permission.
class DashboardTopItemsCard extends StatelessWidget {
  const DashboardTopItemsCard({required this.items, super.key});

  final List<TopItem> items;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              l10n.dashboardTopItems,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            if (items.isEmpty)
              Text(
                l10n.dashboardNoSalesYet,
                style: Theme.of(context).textTheme.bodySmall,
              )
            else
              ...items.map(
                (TopItem item) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(item.name, overflow: TextOverflow.ellipsis),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        formatQty(item.qtyMilli),
                        style: AppTheme.amountTextStyle,
                      ),
                      const SizedBox(width: 14),
                      SizedBox(
                        width: 96,
                        child: Text(
                          '₹${formatRupees(item.amount)}',
                          textAlign: TextAlign.right,
                          style: AppTheme.amountTextStyle.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Low-stock items preview card with direct button to `/items`.
class DashboardLowStockCard extends StatelessWidget {
  const DashboardLowStockCard({
    required this.items,
    required this.onOpenItems,
    super.key,
  });

  final List<ItemRow> items;
  final VoidCallback onOpenItems;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    l10n.dashboardLowStockList,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                TextButton(
                  onPressed: onOpenItems,
                  child: Text(l10n.dashboardOpenItems),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (items.isEmpty)
              Text(
                l10n.dashboardAllStockOk,
                style: Theme.of(context).textTheme.bodySmall,
              )
            else
              ...items.map(
                (ItemRow item) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(item.name, overflow: TextOverflow.ellipsis),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${formatQty(item.stockQtyMilli)} ${item.unit}',
                        style: AppTheme.amountTextStyle.copyWith(
                          color: AppColors.warning,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
