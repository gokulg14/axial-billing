import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/qty.dart';
import '../../../data/database.dart';
import '../../../services/tax_rate_service.dart';

/// Data table displaying inventory items, low-stock badges, and edit actions.
class ItemsTable extends StatelessWidget {
  const ItemsTable({
    required this.items,
    required this.taxRates,
    required this.canEdit,
    required this.selectedIds,
    required this.onToggleSelectAll,
    required this.onToggleRow,
    required this.onEdit,
    required this.onAdjustStock,
    required this.onStockHistory,
    required this.onToggleActive,
    super.key,
  });

  final List<ItemRow> items;
  final Map<int, TaxRateRow> taxRates;
  final bool canEdit;
  final Set<int> selectedIds;
  final ValueChanged<bool> onToggleSelectAll;
  final void Function(int itemId, bool selected) onToggleRow;
  final ValueChanged<ItemRow> onEdit;
  final ValueChanged<ItemRow> onAdjustStock;
  final ValueChanged<ItemRow> onStockHistory;
  final ValueChanged<ItemRow> onToggleActive;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final ButtonStyle compactActionStyle = TextButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      minimumSize: Size.zero,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
    final int visibleSelected = items
        .where((ItemRow i) => selectedIds.contains(i.id))
        .length;
    final bool? selectAllState = items.isEmpty
        ? false
        : (visibleSelected == items.length
              ? true
              : (visibleSelected == 0 ? false : null));

    return SingleChildScrollView(
      scrollDirection: Axis.vertical,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columnSpacing: 16,
          horizontalMargin: 12,
          columns: <DataColumn>[
            if (canEdit)
              DataColumn(
                label: Tooltip(
                  message: l10n.itemsSelectAll,
                  child: Checkbox(
                    tristate: true,
                    value: selectAllState,
                    onChanged: (bool? v) => onToggleSelectAll(v ?? false),
                  ),
                ),
              ),
            DataColumn(label: Text(l10n.name)),
            DataColumn(label: Text(l10n.itemCode)),
            DataColumn(label: Text(l10n.barcode)),
            DataColumn(label: Text(l10n.unitLabel)),
            DataColumn(label: Text(l10n.sellingPrice), numeric: true),
            DataColumn(label: Text(l10n.taxRateLabel)),
            DataColumn(label: Text(l10n.stockLabel), numeric: true),
            DataColumn(label: Text(l10n.status)),
            if (canEdit) DataColumn(label: Text(l10n.actions)),
          ],
          rows: items.map((ItemRow item) {
            final bool isLow =
                item.reorderLevelMilli > 0 &&
                item.stockQtyMilli <= item.reorderLevelMilli;
            final bool active = item.isActive == 1;
            final TaxRateRow? tax = taxRates[item.taxRateId];
            final String taxLabel = tax == null
                ? ''
                : formatTaxPercent(tax.percentX100);

            return DataRow(
              color: isLow
                  ? WidgetStatePropertyAll<Color?>(
                      AppColors.warning.withValues(alpha: 0.1),
                    )
                  : null,
              cells: <DataCell>[
                if (canEdit)
                  DataCell(
                    Checkbox(
                      value: selectedIds.contains(item.id),
                      onChanged: (bool? v) => onToggleRow(item.id, v ?? false),
                    ),
                  ),
                DataCell(
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(item.name),
                      if (isLow) ...<Widget>[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.warning.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            l10n.lowStockBadge,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.warning,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                DataCell(Text(item.code ?? '')),
                DataCell(Text(item.barcode)),
                DataCell(Text(item.unit)),
                DataCell(
                  Text(
                    '₹${formatRupees(item.sellingPrice)}',
                    style: AppTheme.amountTextStyle,
                  ),
                ),
                DataCell(Text(taxLabel)),
                DataCell(
                  Text(
                    formatQty(item.stockQtyMilli),
                    style: AppTheme.amountTextStyle,
                  ),
                ),
                DataCell(
                  Text(
                    active ? l10n.active : l10n.inactive,
                    style: TextStyle(
                      color: active ? AppColors.success : colors.outline,
                    ),
                  ),
                ),
                if (canEdit)
                  DataCell(
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        TextButton(
                          style: compactActionStyle,
                          onPressed: () => onEdit(item),
                          child: Text(l10n.edit),
                        ),
                        TextButton(
                          style: compactActionStyle,
                          onPressed: () => onAdjustStock(item),
                          child: Text(l10n.adjustStock),
                        ),
                        TextButton(
                          style: compactActionStyle,
                          onPressed: () => onStockHistory(item),
                          child: Text(l10n.stockHistory),
                        ),
                        TextButton(
                          style: compactActionStyle,
                          onPressed: () => onToggleActive(item),
                          child: Text(
                            active ? l10n.disableUser : l10n.enableUser,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }
}
