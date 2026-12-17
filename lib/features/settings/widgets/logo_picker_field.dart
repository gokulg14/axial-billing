import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/errors/app_messages.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/logging/app_logger.dart';
import '../../../services/company_service.dart';

/// Opens a file dialog to select an optional PNG or JPG image file.
typedef LogoFilePicker = Future<File?> Function();

/// Provides the platform image file picker (overridable in widget tests).
final Provider<LogoFilePicker> logoFilePickerProvider =
    Provider<LogoFilePicker>(
      (Ref ref) => () async {
        final PlatformFile? picked = await FilePicker.pickFile(
          type: FileType.custom,
          allowedExtensions: <String>['png', 'jpg', 'jpeg'],
        );
        final String? path = picked?.path;
        return path == null || path.isEmpty ? null : File(path);
      },
    );

/// Displays a logo thumbnail preview with Choose/Clear actions backed by [CompanyService.copyLogo].
class LogoPickerField extends ConsumerStatefulWidget {
  const LogoPickerField({
    required this.label,
    required this.kind,
    required this.logoPath,
    required this.onChanged,
    super.key,
  });

  final String label;
  final String kind;
  final String? logoPath;
  final ValueChanged<String?> onChanged;

  @override
  ConsumerState<LogoPickerField> createState() => _LogoPickerFieldState();
}

class _LogoPickerFieldState extends ConsumerState<LogoPickerField> {
  bool _picking = false;
  String? _errorText;

  Future<void> _pick() async {
    if (_picking) {
      return;
    }
    setState(() {
      _picking = true;
      _errorText = null;
    });
    final AppLocalizations l10n = AppLocalizations.of(context);
    try {
      final File? chosen = await ref.read(logoFilePickerProvider)();
      if (chosen == null || !mounted) {
        return;
      }
      final Directory assetsDir = await ref.read(
        assetsDirectoryProvider.future,
      );
      final String copiedPath = await ref
          .read(companyServiceProvider)
          .copyLogo(chosen, assetsDir, kind: widget.kind);
      if (!mounted) {
        return;
      }
      widget.onChanged(copiedPath);
    } on AppException catch (e) {
      if (!mounted) {
        return;
      }
      setState(() => _errorText = localizedMessage(l10n, e));
    } catch (e, st) {
      AppLogger.error('company', 'Failed picking logo', e, st);
      if (!mounted) {
        return;
      }
      setState(() => _errorText = l10n.errUnexpected);
    } finally {
      if (mounted) {
        setState(() => _picking = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final String? path = widget.logoPath;
    final bool hasImage =
        path != null && path.isNotEmpty && File(path).existsSync();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(widget.label, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                border: Border.all(color: colors.outlineVariant),
                borderRadius: BorderRadius.circular(8),
                color: colors.surfaceContainerLow,
              ),
              alignment: Alignment.center,
              child: hasImage
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(7),
                      child: Image.file(
                        File(path),
                        width: 70,
                        height: 70,
                        fit: BoxFit.contain,
                      ),
                    )
                  : Tooltip(
                      message: l10n.noLogoSelected,
                      child: Icon(
                        Icons.image_outlined,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
            ),
            const SizedBox(width: 16),
            OutlinedButton.icon(
              onPressed: _picking ? null : _pick,
              icon: const Icon(Icons.upload_file_outlined, size: 18),
              label: Text(l10n.chooseLogo),
            ),
            if (path != null && path.isNotEmpty) ...<Widget>[
              const SizedBox(width: 8),
              TextButton(
                onPressed: _picking ? null : () => widget.onChanged(null),
                child: Text(l10n.clearLogo),
              ),
            ],
          ],
        ),
        if (_errorText != null) ...<Widget>[
          const SizedBox(height: 6),
          Text(_errorText!, style: TextStyle(color: colors.error)),
        ],
      ],
    );
  }
}
