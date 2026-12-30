import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../services/dashboard_models.dart';

/// Formats integer margin tenth-percent (`500` -> `50.0%`, `-705` -> `-70.5%`).
String formatMarginX10(int marginX10) {
  final String sign = marginX10 < 0 ? '-' : '';
  final int absVal = marginX10.abs();
  return '$sign${absVal ~/ 10}.${absVal % 10}%';
}

/// Role-filtered summary metric cards row for [DashboardScreen].
class DashboardSummaryCards extends StatelessWidget {
  const DashboardSummaryCards({required this.data, super.key});

  final DashboardData data;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final List<Widget> cards = <Widget>[
      _MetricCard(
        label: l10n.dashboardTodaySales,
        valueText: '₹${formatRupees(data.todaySales)}',
        subtitle: l10n.dashboardInvoicesCount('${data.todayInvoices}'),
        accentColor: colors.primary,
      ),
      _MetricCard(
        label: l10n.dashboardMonthSales,
        valueText: '₹${formatRupees(data.monthSales)}',
        subtitle: l10n.dashboardInvoicesCount('${data.monthInvoices}'),
        accentColor: colors.primary,
      ),
      if (data.monthPurchases != null)
        _MetricCard(
          label: l10n.dashboardMonthPurchases,
          valueText: '₹${formatRupees(data.monthPurchases!)}',
          accentColor: colors.secondary,
        ),
      if (data.monthProfit != null)
        _MetricCard(
          label: l10n.dashboardGrossProfit,
          valueText: '₹${formatRupees(data.monthProfit!)}',
          accentColor: data.monthProfit! < 0
              ? AppColors.error
              : AppColors.success,
        ),
      if (data.monthMarginX10 != null)
        _MetricCard(
          label: l10n.dashboardMargin,
          valueText: formatMarginX10(data.monthMarginX10!),
          accentColor: data.monthMarginX10! < 0
              ? AppColors.error
              : AppColors.success,
        ),
      if (data.lowStockCount != null)
        _MetricCard(
          label: l10n.dashboardLowStockCount,
          valueText: '${data.lowStockCount}',
          accentColor: data.lowStockCount! > 0
              ? AppColors.warning
              : AppColors.success,
        ),
    ];

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double spacing = 12;
        final int columns = constraints.maxWidth >= 1050 ? 3 : 2;
        final double cardWidth =
            (constraints.maxWidth - (spacing * (columns - 1))) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: cards
              .map((Widget c) => SizedBox(width: cardWidth, child: c))
              .toList(),
        );
      },
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.valueText,
    required this.accentColor,
    this.subtitle,
  });

  final String label;
  final String valueText;
  final Color accentColor;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: colors.onSurfaceVariant),
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 6),
            Text(
              valueText,
              style: AppTheme.amountTextStyle.copyWith(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: accentColor,
              ),
              overflow: TextOverflow.ellipsis,
            ),
            if (subtitle != null) ...<Widget>[
              const SizedBox(height: 4),
              Text(
                subtitle!,
                style: Theme.of(context).textTheme.bodySmall,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Warning banner prompting Admin/Owner users to take a backup if missing or older than 7 days.
class DashboardBackupReminderBanner extends StatelessWidget {
  const DashboardBackupReminderBanner({
    required this.lastBackup,
    required this.now,
    required this.onOpenBackup,
    super.key,
  });

  final DateTime? lastBackup;
  final DateTime now;
  final VoidCallback onOpenBackup;

  @override
  Widget build(BuildContext context) {
    final DateTime? last = lastBackup;
    final bool overdue =
        last == null || now.difference(last) > const Duration(days: 7);
    if (!overdue) return const SizedBox.shrink();

    final AppLocalizations l10n = AppLocalizations.of(context);
    final String message = last == null
        ? l10n.backupReminderNone
        : l10n.backupReminderOld('${now.difference(last).inDays}');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.12),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.45)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.warning_amber, color: AppColors.warning, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(message)),
          const SizedBox(width: 12),
          FilledButton.tonal(
            onPressed: onOpenBackup,
            child: Text(l10n.backupReminderAction),
          ),
        ],
      ),
    );
  }
}
