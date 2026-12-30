import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../widgets/date_field.dart';

/// Quick range presets supported by [ReportScreen].
enum ReportQuickRange { today, thisMonth, lastMonth, thisFy, custom }

/// Date range selector, Show button, and PDF/CSV export actions for [ReportScreen].
class ReportControlsBar extends StatelessWidget {
  const ReportControlsBar({
    required this.selectedPreset,
    required this.fromDate,
    required this.toDate,
    required this.minDate,
    required this.maxDate,
    required this.canExport,
    required this.exporting,
    required this.onSelectPreset,
    required this.onFromChanged,
    required this.onToChanged,
    required this.onShow,
    required this.onExportPdf,
    required this.onExportCsv,
    required this.onPrint,
    super.key,
  });

  final ReportQuickRange selectedPreset;
  final DateTime fromDate;
  final DateTime toDate;
  final DateTime minDate;
  final DateTime maxDate;
  final bool canExport;
  final bool exporting;
  final ValueChanged<ReportQuickRange> onSelectPreset;
  final ValueChanged<DateTime> onFromChanged;
  final ValueChanged<DateTime> onToChanged;
  final VoidCallback onShow;
  final VoidCallback onExportPdf;
  final VoidCallback onExportCsv;
  final VoidCallback onPrint;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            _presetChip(l10n.reportsRangeToday, ReportQuickRange.today),
            _presetChip(l10n.reportsRangeThisMonth, ReportQuickRange.thisMonth),
            _presetChip(l10n.reportsRangeLastMonth, ReportQuickRange.lastMonth),
            _presetChip(l10n.reportsRangeThisFy, ReportQuickRange.thisFy),
            _presetChip(l10n.reportsRangeCustom, ReportQuickRange.custom),
            const SizedBox(width: 8),
            SizedBox(
              width: 150,
              child: DateField(
                label: l10n.salesFromDate,
                value: fromDate,
                firstDate: minDate,
                lastDate: maxDate,
                onChanged: onFromChanged,
              ),
            ),
            SizedBox(
              width: 150,
              child: DateField(
                label: l10n.salesToDate,
                value: toDate,
                firstDate: minDate,
                lastDate: maxDate,
                onChanged: onToChanged,
              ),
            ),
            FilledButton.icon(
              onPressed: onShow,
              icon: const Icon(Icons.refresh, size: 18),
              label: Text(l10n.reportsShowBtn),
            ),
            OutlinedButton.icon(
              onPressed: canExport && !exporting ? onExportPdf : null,
              icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
              label: Text(l10n.reportsExportPdf),
            ),
            OutlinedButton.icon(
              onPressed: canExport && !exporting ? onExportCsv : null,
              icon: const Icon(Icons.table_view_outlined, size: 18),
              label: Text(l10n.reportsExportCsv),
            ),
            OutlinedButton.icon(
              onPressed: canExport && !exporting ? onPrint : null,
              icon: const Icon(Icons.print_outlined, size: 18),
              label: Text(l10n.printPrintBtn),
            ),
          ],
        ),
      ),
    );
  }

  Widget _presetChip(String label, ReportQuickRange preset) {
    return ChoiceChip(
      label: Text(label),
      selected: selectedPreset == preset,
      onSelected: (_) => onSelectPreset(preset),
    );
  }
}
