import 'package:flutter/material.dart';

import '../core/l10n/app_localizations.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/money.dart';
import '../services/tax_models.dart';

/// Shared right-hand GST totals, optional payment mode / extra options, notes, and save/clear actions panel.
class InvoiceTotalsPanel extends StatelessWidget {
  const InvoiceTotalsPanel({
    required this.totals,
    required this.dimmed,
    required this.canSave,
    required this.saving,
    required this.notesController,
    required this.onNotesChanged,
    required this.onSave,
    required this.onClear,
    this.showPaymentMode = false,
    this.paymentMode = 'cash',
    this.onPaymentModeChanged,
    this.showSaveAndPrint = false,
    this.onSaveAndPrint,
    this.saveAndPrintKind,
    this.onSaveAndPrintKindChanged,
    this.extraControls = const <Widget>[],
    super.key,
  });

  final InvoiceTotals? totals;
  final bool dimmed;
  final bool canSave;
  final bool saving;
  final TextEditingController notesController;
  final ValueChanged<String> onNotesChanged;
  final VoidCallback onSave;
  final VoidCallback onClear;
  final bool showPaymentMode;
  final String paymentMode;
  final ValueChanged<String>? onPaymentModeChanged;
  final bool showSaveAndPrint;
  final VoidCallback? onSaveAndPrint;
  final String? saveAndPrintKind;
  final ValueChanged<String>? onSaveAndPrintKindChanged;
  final List<Widget> extraControls;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool hasIgst = (totals?.igst ?? 0) > 0;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Opacity(
                opacity: dimmed ? 0.5 : 1.0,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _AmountRow(
                      label: l10n.salesSubtotal,
                      paise: totals?.subtotal ?? 0,
                    ),
                    _AmountRow(
                      label: l10n.salesDiscountTotal,
                      paise: -(totals?.discountTotal ?? 0),
                    ),
                    _AmountRow(
                      label: l10n.salesTaxableTotal,
                      paise: totals?.taxableTotal ?? 0,
                    ),
                    const Divider(height: 12),
                    if (hasIgst)
                      _AmountRow(
                        label: l10n.salesIgst,
                        paise: totals?.igst ?? 0,
                      )
                    else ...<Widget>[
                      _AmountRow(
                        label: l10n.salesCgst,
                        paise: totals?.cgst ?? 0,
                      ),
                      _AmountRow(
                        label: l10n.salesSgst,
                        paise: totals?.sgst ?? 0,
                      ),
                    ],
                    _AmountRow(
                      label: l10n.salesRoundOff,
                      paise: totals?.roundOff ?? 0,
                      showSign: true,
                    ),
                    const Divider(height: 16),
                    Text(
                      l10n.salesGrandTotal,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    Text(
                      '₹${formatRupees(totals?.grandTotal ?? 0)}',
                      textAlign: TextAlign.right,
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(color: colors.primary),
                    ),
                  ],
                ),
              ),
              if (showPaymentMode && onPaymentModeChanged != null) ...<Widget>[
                const SizedBox(height: 14),
                Text(
                  l10n.salesPaymentMode,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 6),
                SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: <ButtonSegment<String>>[
                    ButtonSegment<String>(
                      value: 'cash',
                      label: Text(l10n.salesPayCash),
                    ),
                    ButtonSegment<String>(
                      value: 'upi',
                      label: Text(l10n.salesPayUpi),
                    ),
                    ButtonSegment<String>(
                      value: 'card',
                      label: Text(l10n.salesPayCard),
                    ),
                    ButtonSegment<String>(
                      value: 'credit',
                      label: Text(l10n.salesPayCredit),
                    ),
                  ],
                  selected: <String>{paymentMode},
                  onSelectionChanged: (Set<String> s) {
                    if (s.isNotEmpty) onPaymentModeChanged!(s.first);
                  },
                ),
              ],
              if (extraControls.isNotEmpty) ...<Widget>[
                const SizedBox(height: 12),
                ...extraControls,
              ],
              const SizedBox(height: 12),
              TextField(
                controller: notesController,
                maxLength: 500,
                maxLines: 2,
                onChanged: onNotesChanged,
                decoration: InputDecoration(labelText: l10n.salesNotesLabel),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: canSave ? onSave : null,
                icon: saving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined, size: 18),
                label: Text(l10n.salesSaveBtn),
              ),
              if (showSaveAndPrint) ...<Widget>[
                const SizedBox(height: 8),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Tooltip(
                        message: l10n.salesPrintLaterTooltip,
                        child: OutlinedButton.icon(
                          onPressed: canSave ? onSaveAndPrint : null,
                          icon: const Icon(Icons.print_outlined, size: 18),
                          label: Text(l10n.salesSaveAndPrintBtn),
                        ),
                      ),
                    ),
                    if (onSaveAndPrintKindChanged != null) ...<Widget>[
                      const SizedBox(width: 4),
                      PopupMenuButton<String>(
                        tooltip: l10n.printAfterSaveType,
                        enabled: canSave,
                        initialValue: saveAndPrintKind,
                        onSelected: onSaveAndPrintKindChanged,
                        itemBuilder: (BuildContext _) =>
                            <PopupMenuEntry<String>>[
                              CheckedPopupMenuItem<String>(
                                value: 'a4',
                                checked: saveAndPrintKind == 'a4',
                                child: Text(l10n.printFormatA4),
                              ),
                              CheckedPopupMenuItem<String>(
                                value: 'receipt',
                                checked: saveAndPrintKind == 'receipt',
                                child: Text(l10n.printFormatReceipt),
                              ),
                            ],
                        icon: const Icon(Icons.arrow_drop_down),
                      ),
                    ],
                  ],
                ),
              ],
              const SizedBox(height: 8),
              TextButton(
                onPressed: saving ? null : onClear,
                child: Text(l10n.salesClearBtn),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AmountRow extends StatelessWidget {
  const _AmountRow({
    required this.label,
    required this.paise,
    this.showSign = false,
  });

  final String label;
  final int paise;
  final bool showSign;

  @override
  Widget build(BuildContext context) {
    final String formatted = showSign && paise > 0
        ? '+${formatRupees(paise)}'
        : formatRupees(paise);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Text(formatted, style: AppTheme.amountTextStyle),
        ],
      ),
    );
  }
}
