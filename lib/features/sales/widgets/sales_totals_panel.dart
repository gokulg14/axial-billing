import 'package:flutter/material.dart';

import '../../../widgets/invoice_totals_panel.dart';
import '../providers/sales_draft_notifier.dart';

/// Right-hand totals, payment mode, notes, and save/clear actions panel for sales.
class SalesTotalsPanel extends StatelessWidget {
  const SalesTotalsPanel({
    required this.draft,
    required this.canSave,
    required this.notesController,
    required this.onPaymentModeChanged,
    required this.onNotesChanged,
    required this.onSave,
    required this.onSaveAndPrint,
    required this.saveAndPrintKind,
    required this.onSaveAndPrintKindChanged,
    required this.onClear,
    super.key,
  });

  final SalesDraftState draft;
  final bool canSave;
  final TextEditingController notesController;
  final ValueChanged<String> onPaymentModeChanged;
  final ValueChanged<String> onNotesChanged;
  final VoidCallback onSave;
  final VoidCallback onSaveAndPrint;
  final String saveAndPrintKind;
  final ValueChanged<String> onSaveAndPrintKindChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return InvoiceTotalsPanel(
      totals: draft.preview?.totals,
      dimmed: draft.previewError != null,
      canSave: canSave,
      saving: draft.saving,
      notesController: notesController,
      onNotesChanged: onNotesChanged,
      onSave: onSave,
      onClear: onClear,
      showPaymentMode: true,
      paymentMode: draft.paymentMode,
      onPaymentModeChanged: onPaymentModeChanged,
      showSaveAndPrint: true,
      onSaveAndPrint: onSaveAndPrint,
      saveAndPrintKind: saveAndPrintKind,
      onSaveAndPrintKindChanged: onSaveAndPrintKindChanged,
    );
  }
}
