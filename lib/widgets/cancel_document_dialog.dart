import 'package:flutter/material.dart';

import '../core/errors/app_exception.dart';
import '../core/errors/app_messages.dart';
import '../core/l10n/app_localizations.dart';
import '../core/logging/app_logger.dart';
import '../core/theme/app_theme.dart';
import '../services/sales_validation.dart';
import 'app_toast.dart';

/// Prompts for a mandatory 1..200 character cancellation reason and runs [onConfirm].
Future<bool> showCancelDocumentDialog(
  BuildContext context, {
  required String title,
  required String reasonLabel,
  required String confirmLabel,
  required String successMessage,
  required String logArea,
  required Future<void> Function(String reason) onConfirm,
  bool showErrorToast = false,
}) async {
  final bool? cancelled = await showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) => _CancelDocumentDialog(
      title: title,
      reasonLabel: reasonLabel,
      confirmLabel: confirmLabel,
      successMessage: successMessage,
      logArea: logArea,
      onConfirm: onConfirm,
      showErrorToast: showErrorToast,
    ),
  );
  return cancelled ?? false;
}

class _CancelDocumentDialog extends StatefulWidget {
  const _CancelDocumentDialog({
    required this.title,
    required this.reasonLabel,
    required this.confirmLabel,
    required this.successMessage,
    required this.logArea,
    required this.onConfirm,
    required this.showErrorToast,
  });

  final String title;
  final String reasonLabel;
  final String confirmLabel;
  final String successMessage;
  final String logArea;
  final Future<void> Function(String reason) onConfirm;
  final bool showErrorToast;

  @override
  State<_CancelDocumentDialog> createState() => _CancelDocumentDialogState();
}

class _CancelDocumentDialogState extends State<_CancelDocumentDialog> {
  final TextEditingController _reasonController = TextEditingController();
  bool _saving = false;
  String? _errorText;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    final AppLocalizations l10n = AppLocalizations.of(context);
    try {
      final String reason = validateCancelReason(_reasonController.text);
      setState(() {
        _saving = true;
        _errorText = null;
      });
      await widget.onConfirm(reason);
      if (!mounted) return;
      showAppToast(context, widget.successMessage);
      Navigator.of(context).pop(true);
    } on AppException catch (e) {
      if (mounted) {
        final String msg = localizedMessage(l10n, e);
        setState(() => _errorText = msg);
        if (widget.showErrorToast && _saving) {
          showAppToast(context, msg, isError: true);
        }
      }
    } catch (e, st) {
      AppLogger.error(
        widget.logArea,
        'Unexpected error cancelling document',
        e,
        st,
      );
      if (mounted) {
        setState(() => _errorText = l10n.errUnexpected);
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: AlertDialog(
        title: Text(widget.title),
        content: SizedBox(
          width: 460,
          child: TextField(
            controller: _reasonController,
            autofocus: true,
            enabled: !_saving,
            maxLength: 200,
            maxLines: 2,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              labelText: widget.reasonLabel,
              errorText: _errorText,
            ),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: _saving ? null : () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: _saving ? null : _submit,
            child: Text(widget.confirmLabel),
          ),
        ],
      ),
    );
  }
}
