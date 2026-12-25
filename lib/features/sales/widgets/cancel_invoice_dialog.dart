import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/errors/app_messages.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../services/sales_service.dart';
import '../../../services/sales_validation.dart';
import '../../../widgets/app_toast.dart';

/// Prompts for a mandatory 1..200 character reason and calls [SalesService.cancel].
Future<bool> showCancelInvoiceDialog(
  BuildContext context,
  WidgetRef ref, {
  required int invoiceId,
  required String invoiceNo,
}) async {
  final bool? cancelled = await showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) => _CancelInvoiceDialog(
      ref: ref,
      invoiceId: invoiceId,
      invoiceNo: invoiceNo,
    ),
  );
  return cancelled ?? false;
}

class _CancelInvoiceDialog extends StatefulWidget {
  const _CancelInvoiceDialog({
    required this.ref,
    required this.invoiceId,
    required this.invoiceNo,
  });

  final WidgetRef ref;
  final int invoiceId;
  final String invoiceNo;

  @override
  State<_CancelInvoiceDialog> createState() => _CancelInvoiceDialogState();
}

class _CancelInvoiceDialogState extends State<_CancelInvoiceDialog> {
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
      await widget.ref
          .read(salesServiceProvider)
          .cancel(widget.invoiceId, reason);
      if (!mounted) return;
      showAppToast(context, l10n.salesCancelledDone);
      Navigator.of(context).pop(true);
    } on AppException catch (e) {
      if (mounted) {
        setState(() => _errorText = localizedMessage(l10n, e));
      }
    } catch (e, st) {
      AppLogger.error('sales', 'Unexpected error cancelling invoice', e, st);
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
        title: Text('${l10n.salesCancelInvoiceTitle} (${widget.invoiceNo})'),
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
              labelText: l10n.salesCancelReasonLabel,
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
            child: Text(l10n.salesCancelInvoiceConfirm),
          ),
        ],
      ),
    );
  }
}
