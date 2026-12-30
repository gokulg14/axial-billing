import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

import '../../../core/errors/app_exception.dart';
import '../../../core/errors/app_messages.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../services/backup_inspector.dart';

/// Modal confirmation dialog requiring exact `RESTORE` input before replacing live data.
class BackupRestoreConfirmDialog extends StatefulWidget {
  const BackupRestoreConfirmDialog({
    required this.file,
    required this.check,
    required this.fileSizeBytes,
    required this.modifiedAt,
    required this.onConfirm,
    super.key,
  });

  final File file;
  final BackupCheck check;
  final int fileSizeBytes;
  final DateTime modifiedAt;
  final Future<void> Function(String typedConfirmation) onConfirm;

  /// Opens the restore confirmation dialog and returns `true` if restore was staged.
  static Future<bool> show(
    BuildContext context, {
    required File file,
    required BackupCheck check,
    required int fileSizeBytes,
    required DateTime modifiedAt,
    required Future<void> Function(String typedConfirmation) onConfirm,
  }) async {
    final bool? result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext _) => BackupRestoreConfirmDialog(
        file: file,
        check: check,
        fileSizeBytes: fileSizeBytes,
        modifiedAt: modifiedAt,
        onConfirm: onConfirm,
      ),
    );
    return result ?? false;
  }

  @override
  State<BackupRestoreConfirmDialog> createState() =>
      _BackupRestoreConfirmDialogState();
}

class _BackupRestoreConfirmDialogState
    extends State<BackupRestoreConfirmDialog> {
  final TextEditingController _confirmCtrl = TextEditingController();
  bool _submitting = false;
  String? _errorText;

  @override
  void dispose() {
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final AppLocalizations l10n = AppLocalizations.of(context);
    setState(() {
      _submitting = true;
      _errorText = null;
    });
    try {
      await widget.onConfirm(_confirmCtrl.text);
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } on AppException catch (e) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _errorText = localizedMessage(l10n, e);
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _errorText = l10n.errUnexpected;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final String sizeText = _formatFileSize(widget.fileSizeBytes);
    final String name = p.basename(widget.file.path);

    return AlertDialog(
      title: Text(l10n.backupRestoreConfirmTitle),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                l10n.backupRestoreWarning,
                style: TextStyle(
                  color: colors.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              _DetailRow(label: l10n.backupRestoreFileName, value: name),
              _DetailRow(label: l10n.backupRestoreFileSize, value: sizeText),
              _DetailRow(
                label: l10n.backupRestoreInvoiceCount,
                value: '${widget.check.invoiceCount ?? 0}',
              ),
              _DetailRow(
                label: l10n.backupRestoreFileDate,
                value: displayDateTime(widget.modifiedAt),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _confirmCtrl,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: l10n.backupRestoreTypeLabel,
                  errorText: _errorText,
                ),
                onSubmitted: (_) => _submit(),
              ),
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _submitting
              ? null
              : () => Navigator.of(context).pop(false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.error),
          onPressed: _submitting ? null : _submit,
          child: Text(l10n.backupRestoreAction),
        ),
      ],
    );
  }

  static String _formatFileSize(int bytes) {
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
    }
    if (bytes >= 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '$bytes B';
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 120,
            child: Text(label, style: Theme.of(context).textTheme.bodySmall),
          ),
          Expanded(
            child: Text(value, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}
