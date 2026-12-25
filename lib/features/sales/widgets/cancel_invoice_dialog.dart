import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../services/sales_service.dart';
import '../../../widgets/cancel_document_dialog.dart';

/// Prompts for a mandatory 1..200 character reason and calls [SalesService.cancel].
Future<bool> showCancelInvoiceDialog(
  BuildContext context,
  WidgetRef ref, {
  required int invoiceId,
  required String invoiceNo,
}) {
  final AppLocalizations l10n = AppLocalizations.of(context);
  return showCancelDocumentDialog(
    context,
    title: '${l10n.salesCancelInvoiceTitle} ($invoiceNo)',
    reasonLabel: l10n.salesCancelReasonLabel,
    confirmLabel: l10n.salesCancelInvoiceConfirm,
    successMessage: l10n.salesCancelledDone,
    logArea: 'sales',
    onConfirm: (String reason) =>
        ref.read(salesServiceProvider).cancel(invoiceId, reason),
  );
}
