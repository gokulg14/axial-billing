import 'package:flutter/material.dart';

import '../../../core/india/gstin.dart';
import '../../../core/india/states.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/database.dart';

/// Shows a confirmation dialog warning about existing active parties sharing a phone number.
Future<bool> showDuplicatePhoneDialog(
  BuildContext context,
  List<PartyRow> dupes,
) async {
  final AppLocalizations l10n = AppLocalizations.of(context);
  final String names = dupes.map((PartyRow p) => p.name).join(', ');
  final bool? proceed = await showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) => AlertDialog(
      title: Text(l10n.duplicatePhoneTitle),
      content: Text(l10n.duplicatePhoneBody(names)),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(l10n.saveAnyway),
        ),
      ],
    ),
  );
  return proceed ?? false;
}

/// Presentational body fields for creating or editing a customer or supplier.
class PartyFormFields extends StatelessWidget {
  const PartyFormFields({
    required this.saving,
    required this.isWalkIn,
    required this.type,
    required this.stateCode,
    required this.nameController,
    required this.phoneController,
    required this.addressController,
    required this.gstinController,
    required this.errorText,
    required this.onTypeChanged,
    required this.onStateChanged,
    super.key,
  });

  final bool saving;
  final bool isWalkIn;
  final String type;
  final String stateCode;
  final TextEditingController nameController;
  final TextEditingController phoneController;
  final TextEditingController addressController;
  final TextEditingController gstinController;
  final String? errorText;
  final ValueChanged<String> onTypeChanged;
  final ValueChanged<String> onStateChanged;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final String normalizedGstin = normalizeGstin(gstinController.text);
    final bool hasGstin = normalizedGstin.isNotEmpty;
    final bool gstinOk = !hasGstin || isValidGstin(normalizedGstin, stateCode);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        DropdownButtonFormField<String>(
          initialValue: type,
          isExpanded: true,
          decoration: InputDecoration(labelText: l10n.partyType),
          items: <DropdownMenuItem<String>>[
            DropdownMenuItem<String>(
              value: 'customer',
              child: Text(l10n.partyCustomer),
            ),
            DropdownMenuItem<String>(
              value: 'supplier',
              child: Text(l10n.partySupplier),
            ),
            DropdownMenuItem<String>(
              value: 'both',
              child: Text(l10n.partyBoth),
            ),
          ],
          onChanged: (saving || isWalkIn)
              ? null
              : (String? v) {
                  if (v != null) {
                    onTypeChanged(v);
                  }
                },
        ),
        const SizedBox(height: 12),
        TextField(
          controller: nameController,
          enabled: !saving && !isWalkIn,
          autofocus: !isWalkIn,
          decoration: InputDecoration(labelText: l10n.name),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: phoneController,
          autofocus: isWalkIn,
          decoration: InputDecoration(labelText: l10n.phone),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: addressController,
          minLines: 2,
          maxLines: 3,
          decoration: InputDecoration(labelText: l10n.address),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: stateCode,
          isExpanded: true,
          decoration: InputDecoration(labelText: l10n.stateLabel),
          items: <DropdownMenuItem<String>>[
            DropdownMenuItem<String>(value: '', child: Text(l10n.never)),
            ...kIndianStates.entries.map(
              (MapEntry<String, String> entry) => DropdownMenuItem<String>(
                value: entry.key,
                child: Text('${entry.key} - ${entry.value}'),
              ),
            ),
          ],
          onChanged: (saving || isWalkIn)
              ? null
              : (String? v) {
                  if (v != null) {
                    onStateChanged(v);
                  }
                },
        ),
        const SizedBox(height: 12),
        TextField(
          controller: gstinController,
          enabled: !saving && !isWalkIn,
          decoration: InputDecoration(
            labelText: l10n.gstin,
            helperText: hasGstin
                ? (gstinOk ? l10n.gstinValid : l10n.gstinInvalidHint)
                : null,
            helperStyle: TextStyle(
              color: gstinOk ? AppColors.success : colors.error,
            ),
          ),
        ),
        if (errorText != null) ...<Widget>[
          const SizedBox(height: 12),
          Text(errorText!, style: TextStyle(color: colors.error)),
        ],
      ],
    );
  }
}
