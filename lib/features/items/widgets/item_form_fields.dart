import 'package:flutter/material.dart';

import '../../../core/constants/units.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../data/database.dart';
import '../../../widgets/money_field.dart';
import '../../../widgets/qty_field.dart';

/// Presentational body fields for creating or editing an inventory item.
class ItemFormFields extends StatelessWidget {
  const ItemFormFields({
    required this.isEdit,
    required this.saving,
    required this.nameController,
    required this.codeController,
    required this.barcodeController,
    required this.hsnController,
    required this.nameFocus,
    required this.purchaseKey,
    required this.sellingKey,
    required this.mrpKey,
    required this.openingKey,
    required this.reorderKey,
    required this.unit,
    required this.taxRateId,
    required this.taxRates,
    required this.initialPurchasePrice,
    required this.initialSellingPrice,
    required this.initialMrp,
    required this.initialReorderMilli,
    required this.errorText,
    required this.onGenerateBarcode,
    required this.onUnitChanged,
    required this.onTaxRateChanged,
    required this.onPurchaseChanged,
    required this.onSellingChanged,
    required this.onMrpChanged,
    required this.onOpeningChanged,
    required this.onReorderChanged,
    this.initialBarcode,
    super.key,
  });

  final bool isEdit;
  final bool saving;
  final String? initialBarcode;
  final TextEditingController nameController;
  final TextEditingController codeController;
  final TextEditingController barcodeController;
  final TextEditingController hsnController;
  final FocusNode nameFocus;
  final GlobalKey<MoneyFieldState> purchaseKey;
  final GlobalKey<MoneyFieldState> sellingKey;
  final GlobalKey<MoneyFieldState> mrpKey;
  final GlobalKey<QtyFieldState> openingKey;
  final GlobalKey<QtyFieldState> reorderKey;
  final String unit;
  final int? taxRateId;
  final List<TaxRateRow> taxRates;
  final int initialPurchasePrice;
  final int initialSellingPrice;
  final int initialMrp;
  final int initialReorderMilli;
  final String? errorText;
  final VoidCallback onGenerateBarcode;
  final ValueChanged<String> onUnitChanged;
  final ValueChanged<int> onTaxRateChanged;
  final ValueChanged<int?> onPurchaseChanged;
  final ValueChanged<int?> onSellingChanged;
  final ValueChanged<int?> onMrpChanged;
  final ValueChanged<int?> onOpeningChanged;
  final ValueChanged<int?> onReorderChanged;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TextField(
          controller: nameController,
          focusNode: nameFocus,
          autofocus: true,
          decoration: InputDecoration(labelText: l10n.name),
        ),
        const SizedBox(height: 12),
        Row(
          children: <Widget>[
            Expanded(
              child: TextField(
                controller: codeController,
                decoration: InputDecoration(labelText: l10n.itemCode),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: barcodeController,
                decoration: InputDecoration(labelText: l10n.barcode),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: saving ? null : onGenerateBarcode,
              child: Text(l10n.generate),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: <Widget>[
            Expanded(
              child: TextField(
                controller: hsnController,
                decoration: InputDecoration(labelText: l10n.hsnCode),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: unit,
                isExpanded: true,
                decoration: InputDecoration(labelText: l10n.unitLabel),
                items: kUnits
                    .map(
                      (String u) =>
                          DropdownMenuItem<String>(value: u, child: Text(u)),
                    )
                    .toList(),
                onChanged: saving
                    ? null
                    : (String? v) {
                        if (v != null) {
                          onUnitChanged(v);
                        }
                      },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonFormField<int>(
                initialValue: taxRateId,
                isExpanded: true,
                decoration: InputDecoration(labelText: l10n.taxRateLabel),
                items: taxRates
                    .map(
                      (TaxRateRow r) => DropdownMenuItem<int>(
                        value: r.id,
                        child: Text(r.name),
                      ),
                    )
                    .toList(),
                onChanged: saving
                    ? null
                    : (int? v) {
                        if (v != null) {
                          onTaxRateChanged(v);
                        }
                      },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: <Widget>[
            Expanded(
              child: MoneyField(
                key: purchaseKey,
                label: l10n.purchasePrice,
                initialPaise: isEdit ? initialPurchasePrice : null,
                onChanged: onPurchaseChanged,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: MoneyField(
                key: sellingKey,
                label: l10n.sellingPrice,
                initialPaise: isEdit ? initialSellingPrice : null,
                onChanged: onSellingChanged,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: MoneyField(
                key: mrpKey,
                label: l10n.mrpLabel,
                initialPaise: isEdit ? initialMrp : null,
                onChanged: onMrpChanged,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: <Widget>[
            if (!isEdit) ...<Widget>[
              Expanded(
                child: QtyField(
                  key: openingKey,
                  label: l10n.openingStock,
                  onChanged: onOpeningChanged,
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: QtyField(
                key: reorderKey,
                label: l10n.reorderLevel,
                initialMilli: isEdit ? initialReorderMilli : null,
                onChanged: onReorderChanged,
              ),
            ),
          ],
        ),
        if (errorText != null) ...<Widget>[
          const SizedBox(height: 12),
          Text(errorText!, style: TextStyle(color: colors.error)),
        ],
      ],
    );
  }
}
