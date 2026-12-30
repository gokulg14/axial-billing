import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../data/database.dart';

/// Top price-source switch and global "Copies = stock" action for `LabelPrintDialog`.
class LabelPrintTopBar extends StatelessWidget {
  const LabelPrintTopBar({
    required this.useMrp,
    required this.onUseMrpChanged,
    required this.onSetAllCopiesToStock,
    super.key,
  });

  final bool useMrp;
  final ValueChanged<bool> onUseMrpChanged;
  final VoidCallback onSetAllCopiesToStock;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        Text(
          '${l10n.labelsPriceSource}:',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        SegmentedButton<bool>(
          showSelectedIcon: false,
          segments: <ButtonSegment<bool>>[
            ButtonSegment<bool>(
              value: false,
              label: Text(l10n.labelsSellingPrice),
            ),
            ButtonSegment<bool>(value: true, label: Text(l10n.labelsMrpPrice)),
          ],
          selected: <bool>{useMrp},
          onSelectionChanged: (Set<bool> s) {
            if (s.isNotEmpty) onUseMrpChanged(s.first);
          },
        ),
        OutlinedButton(
          onPressed: onSetAllCopiesToStock,
          child: Text(l10n.labelsCopiesAllStock),
        ),
      ],
    );
  }
}

/// Warning banner listing selected items that lack a barcode.
class MissingBarcodeBanner extends StatelessWidget {
  const MissingBarcodeBanner({required this.names, super.key});

  final List<String> names;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.14),
        border: Border.all(color: AppColors.warning),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        l10n.labelsNoBarcodeWarning(names.join(', ')),
        style: const TextStyle(fontSize: 12.5),
      ),
    );
  }
}

/// Single item row with copies text field and "Copies = stock" button.
class LabelItemConfigRow extends StatelessWidget {
  const LabelItemConfigRow({
    required this.item,
    required this.copiesController,
    required this.onCopiesFromStock,
    super.key,
  });

  final ItemRow item;
  final TextEditingController copiesController;
  final VoidCallback onCopiesFromStock;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool missingBarcode = item.barcode.trim().isEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  item.name,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                Text(
                  missingBarcode ? '—' : item.barcode,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 78,
            child: TextField(
              controller: copiesController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: l10n.labelsCopiesColumn),
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: onCopiesFromStock,
            child: Text(l10n.labelsCopiesEqStock),
          ),
        ],
      ),
    );
  }
}
