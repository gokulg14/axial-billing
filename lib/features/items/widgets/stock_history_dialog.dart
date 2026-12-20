import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/qty.dart';
import '../../../data/database.dart';
import '../../../services/item_service.dart';

/// Displays the stock ledger history and running balance for [item].
Future<void> showStockHistoryDialog(
  BuildContext context,
  WidgetRef ref,
  ItemRow item,
) {
  return showDialog<void>(
    context: context,
    builder: (BuildContext dialogContext) =>
        _StockHistoryDialog(ref: ref, item: item),
  );
}

class _StockHistoryDialog extends StatelessWidget {
  const _StockHistoryDialog({required this.ref, required this.item});

  final WidgetRef ref;
  final ItemRow item;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);

    return AlertDialog(
      title: Text('${l10n.stockHistory} — ${item.name}'),
      content: SizedBox(
        width: 560,
        height: 400,
        child: FutureBuilder<List<StockMovementEntry>>(
          future: ref.read(itemServiceProvider).movements(item.id),
          builder:
              (
                BuildContext context,
                AsyncSnapshot<List<StockMovementEntry>> snap,
              ) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return Center(child: Text(l10n.errUnexpected));
                }
                final List<StockMovementEntry> entries =
                    snap.data ?? <StockMovementEntry>[];
                if (entries.isEmpty) {
                  return Center(child: Text(l10n.noMovementsFound));
                }

                return SingleChildScrollView(
                  child: DataTable(
                    columns: <DataColumn>[
                      DataColumn(label: Text(l10n.date)),
                      DataColumn(label: Text(l10n.moveTypeLabel)),
                      DataColumn(label: Text(l10n.stockIn), numeric: true),
                      DataColumn(label: Text(l10n.stockOut), numeric: true),
                      DataColumn(label: Text(l10n.balanceLabel), numeric: true),
                      DataColumn(label: Text(l10n.noteLabel)),
                    ],
                    rows: entries.map((StockMovementEntry entry) {
                      final StockMovementRow m = entry.movement;
                      return DataRow(
                        cells: <DataCell>[
                          DataCell(Text(displayDate(m.moveDate))),
                          DataCell(Text(m.refType)),
                          DataCell(
                            Text(
                              m.qtyInMilli > 0 ? formatQty(m.qtyInMilli) : '-',
                              style: AppTheme.amountTextStyle,
                            ),
                          ),
                          DataCell(
                            Text(
                              m.qtyOutMilli > 0
                                  ? formatQty(m.qtyOutMilli)
                                  : '-',
                              style: AppTheme.amountTextStyle,
                            ),
                          ),
                          DataCell(
                            Text(
                              formatQty(entry.balanceMilli),
                              style: AppTheme.amountTextStyle,
                            ),
                          ),
                          DataCell(Text(m.note)),
                        ],
                      );
                    }).toList(),
                  ),
                );
              },
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.confirm),
        ),
      ],
    );
  }
}
