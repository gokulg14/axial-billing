import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/errors/app_messages.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/session/permission.dart';
import '../../../core/session/role.dart';
import '../../../core/session/session_provider.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/qty.dart';
import '../../../data/database.dart';
import '../../../services/item_service.dart';
import '../../../services/tax_models.dart';
import '../../../widgets/app_toast.dart';
import '../../../widgets/invoice_lines_grid.dart';
import '../../../widgets/invoice_totals_panel.dart';
import '../../../widgets/search_field.dart';
import '../../items/widgets/item_form_dialog.dart';
import '../providers/purchase_draft_notifier.dart';
import '../providers/purchase_providers.dart';

/// Builds [GridLine] items for [PurchaseEntryScreen] (purchases add stock, so no stock warning).
List<GridLine> buildPurchaseGridLines(
  PurchaseDraftState draft,
  Map<int, TaxRateRow> taxRates,
) {
  final List<LineResult>? results = draft.preview?.lines;
  return List<GridLine>.generate(draft.lines.length, (int i) {
    final DraftLine line = draft.lines[i];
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
    );
  });
}

/// Split workspace (item search + lines grid + right totals panel) for [PurchaseEntryScreen].
class PurchaseEntryWorkspace extends ConsumerWidget {
  const PurchaseEntryWorkspace({
    required this.itemSearchKey,
    required this.draft,
    required this.gridLines,
    required this.ui,
    required this.canSave,
    required this.notesController,
    required this.onRefocusSearch,
    required this.onSave,
    required this.onClear,
    super.key,
  });

  final GlobalKey<SearchFieldState<ItemRow>> itemSearchKey;
  final PurchaseDraftState draft;
  final List<GridLine> gridLines;
  final SalesUiSettings ui;
  final bool canSave;
  final TextEditingController notesController;
  final VoidCallback onRefocusSearch;
  final VoidCallback onSave;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final PurchaseDraftNotifier notifier = ref.read(
      purchaseDraftProvider.notifier,
    );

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
                hint: l10n.purchasesItemSearchHint,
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
                      '${l10n.purchasesCostLineHint(formatRupees(item.purchasePrice))} • ${l10n.salesStockLineHint(formatQty(item.stockQtyMilli))}',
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
                  rateLabel: l10n.purchasesCostRateColumn,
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
          child: InvoiceTotalsPanel(
            totals: draft.preview?.totals,
            dimmed: draft.previewError != null,
            canSave: canSave,
            saving: draft.saving,
            notesController: notesController,
            onNotesChanged: notifier.setNotes,
            onSave: onSave,
            onClear: onClear,
            showPaymentMode: false,
            showSaveAndPrint: false,
            extraControls: <Widget>[
              if (!draft.isEditing)
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: draft.updateItemPrices,
                  onChanged: (bool? v) =>
                      notifier.setUpdateItemPrices(v ?? true),
                  title: Text(l10n.purchasesUpdateItemPrices),
                )
              else
                Text(
                  l10n.purchasesUpdateItemPricesEditNote,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FocusItemSearchIntent extends Intent {
  const _FocusItemSearchIntent();
}

class _SavePurchaseIntent extends Intent {
  const _SavePurchaseIntent();
}

class _ClearPurchaseIntent extends Intent {
  const _ClearPurchaseIntent();
}

/// Keyboard shortcut wrapper (`F2`, `F5`, `Ctrl+N`, `Esc`) for [PurchaseEntryScreen].
class PurchaseEntryShortcuts extends StatelessWidget {
  const PurchaseEntryShortcuts({
    required this.canSave,
    required this.onFocusSearch,
    required this.onSave,
    required this.onClear,
    required this.child,
    super.key,
  });

  final bool canSave;
  final VoidCallback onFocusSearch;
  final VoidCallback onSave;
  final VoidCallback onClear;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Shortcuts(
      shortcuts: const <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.f2): _FocusItemSearchIntent(),
        SingleActivator(LogicalKeyboardKey.f5): _SavePurchaseIntent(),
        SingleActivator(LogicalKeyboardKey.keyN, control: true):
            _ClearPurchaseIntent(),
        SingleActivator(LogicalKeyboardKey.escape): _ClearPurchaseIntent(),
      },
      child: Actions(
        actions: <Type, Action<Intent>>{
          _FocusItemSearchIntent: CallbackAction<_FocusItemSearchIntent>(
            onInvoke: (_) {
              onFocusSearch();
              return null;
            },
          ),
          _SavePurchaseIntent: CallbackAction<_SavePurchaseIntent>(
            onInvoke: (_) {
              if (canSave) onSave();
              return null;
            },
          ),
          _ClearPurchaseIntent: CallbackAction<_ClearPurchaseIntent>(
            onInvoke: (_) {
              onClear();
              return null;
            },
          ),
        },
        child: child,
      ),
    );
  }
}
