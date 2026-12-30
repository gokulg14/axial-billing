import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../settings/widgets/logo_picker_field.dart';

/// Application branding card for [OwnerToolsScreen].
class OwnerBrandingCard extends StatelessWidget {
  const OwnerBrandingCard({
    required this.appNameController,
    required this.logoPath,
    required this.saving,
    required this.errorText,
    required this.onLogoChanged,
    required this.onSave,
    super.key,
  });

  final TextEditingController appNameController;
  final String? logoPath;
  final bool saving;
  final String? errorText;
  final ValueChanged<String?> onLogoChanged;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(l10n.brandingTitle, style: textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(
              l10n.brandingNote,
              style: textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: appNameController,
              decoration: InputDecoration(labelText: l10n.brandingAppName),
            ),
            const SizedBox(height: 16),
            LogoPickerField(
              label: l10n.brandingAppLogo,
              kind: 'app',
              logoPath: logoPath,
              onChanged: onLogoChanged,
            ),
            if (errorText != null) ...<Widget>[
              const SizedBox(height: 16),
              Text(errorText!, style: TextStyle(color: colors.error)),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed: saving ? null : onSave,
              child: Text(l10n.save),
            ),
          ],
        ),
      ),
    );
  }
}

/// Prompts the Owner to type `RESTORE` before rolling back demo data.
Future<String?> promptRemoveDemoConfirmation(
  BuildContext context,
  AppLocalizations l10n,
) {
  return showDialog<String>(
    context: context,
    builder: (BuildContext _) => _RemoveDemoConfirmDialog(l10n: l10n),
  );
}

class _RemoveDemoConfirmDialog extends StatefulWidget {
  const _RemoveDemoConfirmDialog({required this.l10n});

  final AppLocalizations l10n;

  @override
  State<_RemoveDemoConfirmDialog> createState() =>
      _RemoveDemoConfirmDialogState();
}

class _RemoveDemoConfirmDialogState extends State<_RemoveDemoConfirmDialog> {
  final TextEditingController _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = widget.l10n;
    return AlertDialog(
      title: Text(l10n.ownerRemoveDemoBtn),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              l10n.ownerRemoveDemoConfirm,
              style: const TextStyle(color: AppColors.error),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _ctrl,
              autofocus: true,
              decoration: InputDecoration(
                labelText: l10n.backupRestoreTypeLabel,
              ),
              onSubmitted: (_) => Navigator.of(context).pop(_ctrl.text),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.error),
          onPressed: () => Navigator.of(context).pop(_ctrl.text),
          child: Text(l10n.ownerRemoveDemoBtn),
        ),
      ],
    );
  }
}
