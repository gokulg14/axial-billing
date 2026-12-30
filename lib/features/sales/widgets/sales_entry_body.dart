import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/errors/app_messages.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/session/permission.dart';
import '../../../core/session/role.dart';
import '../../../core/session/session_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/qty.dart';
import '../../../data/database.dart';
import '../../../services/item_service.dart';
import '../../../services/tax_models.dart';
import '../../../widgets/app_toast.dart';
import '../../../widgets/invoice_lines_grid.dart';
import '../../../widgets/search_field.dart';
import '../../items/widgets/item_form_dialog.dart';
import '../providers/sales_draft_notifier.dart';
import '../providers/sales_providers.dart';
import 'sales_totals_panel.dart';

/// Builds [GridLine] items with stock warnings computed per item.
List<GridLine> buildSalesGridLines(
  AppLocalizations l10n,
  SalesDraftState draft,
  Map<int, TaxRateRow> taxRates,
  SalesUiSettings ui,
) {
  final Map<int, int> totalUsed = <int, int>{};
  for (final DraftLine line in draft.lines) {
    totalUsed[line.item.id] = (totalUsed[line.item.id] ?? 0) + line.qtyMilli;
  }
  final List<LineResult>? results = draft.preview?.lines;
  return List<GridLine>.generate(draft.lines.length, (int i) {
    final DraftLine line = draft.lines[i];
    final int available =
        line.item.stockQtyMilli + (draft.originalQtyByItem[line.item.id] ?? 0);
    final bool short =
        !ui.allowNegativeStock && (totalUsed[line.item.id] ?? 0) > available;
    final int? lineTotal = results != null && i < results.length
        ? results[i].total
        : null;
    return GridLine(
      itemId: line.item.id,
      name: line.item.name,
      hsn: line.item.hsn,
      unit: line.item.unit,
      qtyMilli: line.qtyMilli,
      rate: line.rate,
      discountValue: line.discountValue,
      taxPercentX100: taxRates[line.item.taxRateId]?.percentX100 ?? 0,
      lineTotal: lineTotal,
      warning: short ? l10n.errNotEnoughStock(line.item.name) : null,
    );
  });
}

/// Split workspace (item search + lines grid + right totals panel) for [SalesEntryScreen].
class SalesEntryWorkspace extends ConsumerWidget {
  const SalesEntryWorkspace({
    required this.itemSearchKey,
    required this.draft,
    required this.gridLines,
    required this.ui,
    required this.canSave,
    required this.notesController,
    required this.onRefocusSearch,
    required this.onSave,
    required this.onSaveAndPrint,
    required this.saveAndPrintKind,
    required this.onSaveAndPrintKindChanged,
    required this.onClear,
    super.key,
  });

  final GlobalKey<SearchFieldState<ItemRow>> itemSearchKey;
  final SalesDraftState draft;
  final List<GridLine> gridLines;
  final SalesUiSettings ui;
  final bool canSave;
  final TextEditingController notesController;
  final VoidCallback onRefocusSearch;
  final VoidCallback onSave;
  final VoidCallback onSaveAndPrint;
  final String saveAndPrintKind;
  final ValueChanged<String> onSaveAndPrintKindChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final SalesDraftNotifier notifier = ref.read(salesDraftProvider.notifier);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Expanded(
          flex: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              SearchField<ItemRow>(
                key: itemSearchKey,
                autofocus: true,
                hint: l10n.salesSearchItemHint,
                search: (String q) => ref.read(itemServiceProvider).search(q),
                exactMatch: (String q) =>
                    ref.read(itemServiceProvider).findByBarcode(q),
                onBarcodeNotFound: (String code) {
                  final Role role =
                      ref.read(sessionProvider)?.role ?? Role.user;
                  final bool canAddItem = role.can(Permission.editItems);
                  showAppToast(
                    context,
                    l10n.errBarcodeNotFound,
                    isError: true,
                    actionLabel: canAddItem ? l10n.itemsAddWithBarcode : null,
                    onAction: canAddItem
                        ? () async {
                            await showItemFormDialog(
                              context,
                              ref,
                              initialBarcode: code,
                            );
                            if (context.mounted) {
                              onRefocusSearch();
                            }
                          }
                        : null,
                  );
                  onRefocusSearch();
                },
                itemBuilder: (BuildContext context, ItemRow item) {
                  return ListTile(
                    dense: true,
                    title: Text(item.name),
                    subtitle: Text(
                      '₹${formatRupees(item.sellingPrice)} • ${l10n.salesStockLineHint(formatQty(item.stockQtyMilli))}',
                    ),
                  );
                },
                onSelected: (ItemRow item) {
                  try {
                    notifier.addItem(item);
                  } on AppException catch (e) {
                    showAppToast(
                      context,
                      localizedMessage(l10n, e),
                      isError: true,
                    );
                  }
                  onRefocusSearch();
                },
              ),
              const SizedBox(height: 8),
              Expanded(
                child: InvoiceLinesGrid(
                  lines: gridLines,
                  discountMode: ui.discountMode,
                  showDiscount: true,
                  rateLabel: l10n.salesGridRate,
                  onQtyChanged: notifier.setQty,
                  onRateChanged: notifier.setRate,
                  onDiscountChanged: notifier.setDiscount,
                  onRemove: (int index) {
                    notifier.removeLine(index);
                    onRefocusSearch();
                  },
                ),
              ),
              if (draft.previewError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    localizedMessage(l10n, draft.previewError!),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 300,
          child: SalesTotalsPanel(
            draft: draft,
            canSave: canSave,
            notesController: notesController,
            onPaymentModeChanged: notifier.setPaymentMode,
            onNotesChanged: notifier.setNotes,
            onSave: onSave,
            onSaveAndPrint: onSaveAndPrint,
            saveAndPrintKind: saveAndPrintKind,
            onSaveAndPrintKindChanged: onSaveAndPrintKindChanged,
            onClear: onClear,
          ),
        ),
      ],
    );
  }
}

/// Warning banner shown when company setup is incomplete.
class SalesSetupBanner extends StatelessWidget {
  const SalesSetupBanner({
    required this.canOpenSetup,
    required this.onOpenSetup,
    super.key,
  });

  final bool canOpenSetup;
  final VoidCallback onOpenSetup;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.14),
        border: Border.all(color: AppColors.warning),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.warning_amber_rounded, color: AppColors.warning),
          const SizedBox(width: 8),
          Expanded(child: Text(l10n.errCompanySetup)),
          if (canOpenSetup)
            TextButton(
              onPressed: onOpenSetup,
              child: Text(l10n.salesOpenSetup),
            ),
        ],
      ),
    );
  }
}
