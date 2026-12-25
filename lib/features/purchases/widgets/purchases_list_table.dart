import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/money.dart';
import '../../../services/purchase_service.dart';

/// Fixed-header table displaying purchase entries with greyed cancelled rows and actions.
class PurchasesListTable extends StatelessWidget {
  const PurchasesListTable({
    required this.rows,
    required this.canEditCancel,
    required this.onView,
    required this.onEdit,
    required this.onCancel,
    super.key,
  });

  final List<PurchaseListRow> rows;
  final bool canEditCancel;
  final ValueChanged<PurchaseListRow> onView;
  final ValueChanged<PurchaseListRow> onEdit;
  final ValueChanged<PurchaseListRow> onCancel;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextStyle headStyle =
        (Theme.of(context).textTheme.bodySmall ?? const TextStyle(fontSize: 13))
            .copyWith(fontWeight: FontWeight.w600);

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: <Widget>[
          Container(
            color: colors.surfaceContainerHighest.withValues(alpha: 0.5),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Row(
              children: <Widget>[
                Expanded(
                  flex: 2,
                  child: Text(l10n.purchasesEntryNoLabel, style: headStyle),
                ),
                const SizedBox(width: 8),
                SizedBox(width: 96, child: Text(l10n.date, style: headStyle)),
                const SizedBox(width: 8),
                Expanded(
                  flex: 3,
                  child: Text(l10n.purchasesSupplierLabel, style: headStyle),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: Text(
                    l10n.purchasesSupplierInvNoLabel,
                    style: headStyle,
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 112,
                  child: Text(
                    l10n.salesGrandTotal,
                    textAlign: TextAlign.right,
                    style: headStyle,
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(width: 90, child: Text(l10n.status, style: headStyle)),
                const SizedBox(width: 8),
                SizedBox(
                  width: 196,
                  child: Text(l10n.actions, style: headStyle),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView.separated(
              itemCount: rows.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (BuildContext context, int i) =>
                  _buildRow(context, l10n, colors, rows[i]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRow(
    BuildContext context,
    AppLocalizations l10n,
    ColorScheme colors,
    PurchaseListRow row,
  ) {
    final bool isActive = row.purchase.status == 'active';
    final TextStyle style =
        (Theme.of(context).textTheme.bodySmall ?? const TextStyle(fontSize: 13))
            .copyWith(color: isActive ? null : colors.outline);
    final ButtonStyle compactBtn = TextButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      minimumSize: const Size(0, 32),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );

    return Container(
      color: isActive
          ? null
          : colors.surfaceContainerHighest.withValues(alpha: 0.35),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: Row(
        children: <Widget>[
          Expanded(
            flex: 2,
            child: Text(
              row.purchase.entryNo,
              style: style,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 96,
            child: Text(displayDate(row.purchase.invoiceDate), style: style),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 3,
            child: Text(
              row.supplierName,
              style: style,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: Text(
              row.purchase.supplierInvoiceNo,
              style: style,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 112,
            child: Text(
              '₹${formatRupees(row.purchase.grandTotal)}',
              textAlign: TextAlign.right,
              style: style.copyWith(
                fontFeatures: AppTheme.amountTextStyle.fontFeatures,
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 90,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: (isActive ? AppColors.success : colors.outline)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  isActive ? l10n.active : l10n.salesStatusCancelled,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: isActive ? AppColors.success : colors.outline,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 196,
            child: Wrap(
              spacing: 2,
              children: <Widget>[
                TextButton(
                  style: compactBtn,
                  onPressed: () => onView(row),
                  child: Text(l10n.salesViewAction),
                ),
                if (canEditCancel && isActive) ...<Widget>[
                  TextButton(
                    style: compactBtn,
                    onPressed: () => onEdit(row),
                    child: Text(l10n.edit),
                  ),
                  TextButton(
                    style: compactBtn.copyWith(
                      foregroundColor: const WidgetStatePropertyAll<Color>(
                        AppColors.error,
                      ),
                    ),
                    onPressed: () => onCancel(row),
                    child: Text(l10n.cancel),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
