import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../services/print/printer_gateway.dart';

/// Holds text controllers for the barcode label grid dimensions on [PrintersTab].
class LabelGridControllers {
  LabelGridControllers();

  final TextEditingController columns = TextEditingController();
  final TextEditingController rows = TextEditingController();
  final TextEditingController widthMm = TextEditingController();
  final TextEditingController heightMm = TextEditingController();
  final TextEditingController marginTopMm = TextEditingController();
  final TextEditingController marginLeftMm = TextEditingController();
  final TextEditingController gapXMm = TextEditingController();
  final TextEditingController gapYMm = TextEditingController();

  void loadFromMap(Map<String, String> values) {
    columns.text = values['label_columns'] ?? '3';
    rows.text = values['label_rows'] ?? '8';
    widthMm.text = values['label_width_mm'] ?? '70';
    heightMm.text = values['label_height_mm'] ?? '37';
    marginTopMm.text = values['label_margin_top_mm'] ?? '4.5';
    marginLeftMm.text = values['label_margin_left_mm'] ?? '0';
    gapXMm.text = values['label_gap_x_mm'] ?? '0';
    gapYMm.text = values['label_gap_y_mm'] ?? '0';
  }

  void resetToDefaults() {
    columns.text = '3';
    rows.text = '8';
    widthMm.text = '70';
    heightMm.text = '37';
    marginTopMm.text = '4.5';
    marginLeftMm.text = '0';
    gapXMm.text = '0';
    gapYMm.text = '0';
  }

  void dispose() {
    columns.dispose();
    rows.dispose();
    widthMm.dispose();
    heightMm.dispose();
    marginTopMm.dispose();
    marginLeftMm.dispose();
    gapXMm.dispose();
    gapYMm.dispose();
  }
}

/// Renders the A4 label sheet dimension fields and Reset button on [PrintersTab].
class PrintersLabelGridSection extends StatelessWidget {
  const PrintersLabelGridSection({
    required this.controllers,
    required this.onResetDefaults,
    super.key,
  });

  final LabelGridControllers controllers;
  final VoidCallback onResetDefaults;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                l10n.printLabelGridTitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            TextButton.icon(
              onPressed: onResetDefaults,
              icon: const Icon(Icons.restore, size: 18),
              label: Text(l10n.printResetLabelDefaults),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: <Widget>[
            _numField(controllers.columns, l10n.printLabelColumns),
            _numField(controllers.rows, l10n.printLabelRows),
            _numField(controllers.widthMm, l10n.printLabelWidthMm),
            _numField(controllers.heightMm, l10n.printLabelHeightMm),
            _numField(controllers.marginTopMm, l10n.printLabelMarginTopMm),
            _numField(controllers.marginLeftMm, l10n.printLabelMarginLeftMm),
            _numField(controllers.gapXMm, l10n.printLabelGapXMm),
            _numField(controllers.gapYMm, l10n.printLabelGapYMm),
          ],
        ),
      ],
    );
  }

  Widget _numField(TextEditingController c, String label) => SizedBox(
    width: 155,
    child: TextField(
      controller: c,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: label),
    ),
  );
}

/// Printer dropdown + Test print row for [PrintersTab].
class PrinterPickerRow extends StatelessWidget {
  const PrinterPickerRow({
    required this.label,
    required this.value,
    required this.installedPrinters,
    required this.testing,
    required this.onChanged,
    required this.onTestPrint,
    super.key,
  });

  final String label;
  final String value;
  final List<PrinterInfo> installedPrinters;
  final bool testing;
  final ValueChanged<String> onChanged;
  final VoidCallback onTestPrint;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool missingSaved =
        value.isNotEmpty &&
        !installedPrinters.any((PrinterInfo info) => info.name == value);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: <Widget>[
        Expanded(
          child: DropdownButtonFormField<String>(
            initialValue: value,
            isExpanded: true,
            decoration: InputDecoration(labelText: label),
            items: <DropdownMenuItem<String>>[
              DropdownMenuItem<String>(
                value: '',
                child: Text(l10n.printAskEveryTime),
              ),
              for (final PrinterInfo info in installedPrinters)
                DropdownMenuItem<String>(
                  value: info.name,
                  child: Text(
                    info.available
                        ? info.name
                        : l10n.printPrinterOfflineOption(info.name),
                  ),
                ),
              if (missingSaved)
                DropdownMenuItem<String>(
                  value: value,
                  child: Text(l10n.printPrinterNotFoundOption(value)),
                ),
            ],
            onChanged: (String? v) {
              if (v != null) onChanged(v);
            },
          ),
        ),
        const SizedBox(width: 12),
        OutlinedButton.icon(
          onPressed: testing ? null : onTestPrint,
          icon: const Icon(Icons.print_outlined, size: 18),
          label: Text(l10n.printTestPrint),
        ),
      ],
    );
  }
}

/// Receipt width and Save & Print default format selectors for [PrintersTab].
class PrinterFormatControls extends StatelessWidget {
  const PrinterFormatControls({
    required this.receiptWidthMm,
    required this.afterSaveType,
    required this.onReceiptWidthChanged,
    required this.onAfterSaveTypeChanged,
    super.key,
  });

  final String receiptWidthMm;
  final String afterSaveType;
  final ValueChanged<String> onReceiptWidthChanged;
  final ValueChanged<String> onAfterSaveTypeChanged;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Wrap(
      spacing: 24,
      runSpacing: 12,
      children: <Widget>[
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              l10n.printReceiptWidth,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 6),
            SegmentedButton<String>(
              showSelectedIcon: false,
              segments: <ButtonSegment<String>>[
                ButtonSegment<String>(
                  value: '58',
                  label: Text(l10n.printReceipt58),
                ),
                ButtonSegment<String>(
                  value: '80',
                  label: Text(l10n.printReceipt80),
                ),
              ],
              selected: <String>{receiptWidthMm},
              onSelectionChanged: (Set<String> s) {
                if (s.isNotEmpty) onReceiptWidthChanged(s.first);
              },
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              l10n.printAfterSaveType,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 6),
            SegmentedButton<String>(
              showSelectedIcon: false,
              segments: <ButtonSegment<String>>[
                ButtonSegment<String>(
                  value: 'a4',
                  label: Text(l10n.printFormatA4),
                ),
                ButtonSegment<String>(
                  value: 'receipt',
                  label: Text(l10n.printFormatReceipt),
                ),
              ],
              selected: <String>{afterSaveType},
              onSelectionChanged: (Set<String> s) {
                if (s.isNotEmpty) onAfterSaveTypeChanged(s.first);
              },
            ),
          ],
        ),
      ],
    );
  }
}
