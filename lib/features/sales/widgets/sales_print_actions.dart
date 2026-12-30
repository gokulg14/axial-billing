import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/errors/app_messages.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/logging/app_logger.dart';
import '../../../services/print/receipt_pdf.dart';
import '../../../services/print_service.dart';
import '../../../services/settings_service.dart';
import '../../../widgets/app_toast.dart';
import '../../../widgets/print_preview_dialog.dart';

class _FocusSearchIntent extends Intent {
  const _FocusSearchIntent();
}

class _SaveSaleShortcutIntent extends Intent {
  const _SaveSaleShortcutIntent();
}

class _SaveAndPrintShortcutIntent extends Intent {
  const _SaveAndPrintShortcutIntent();
}

class _ClearSaleShortcutIntent extends Intent {
  const _ClearSaleShortcutIntent();
}

/// Wraps [child] with the F2 / F5 / F8 / Ctrl+N / Esc keyboard shortcuts for Sales Entry.
class SalesEntryShortcuts extends StatelessWidget {
  const SalesEntryShortcuts({
    required this.canSave,
    required this.onFocusSearch,
    required this.onSave,
    required this.onSaveAndPrint,
    required this.onClear,
    required this.child,
    super.key,
  });

  final bool canSave;
  final VoidCallback onFocusSearch;
  final VoidCallback onSave;
  final VoidCallback onSaveAndPrint;
  final VoidCallback onClear;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Shortcuts(
      shortcuts: const <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.f2): _FocusSearchIntent(),
        SingleActivator(LogicalKeyboardKey.f5): _SaveSaleShortcutIntent(),
        SingleActivator(LogicalKeyboardKey.f8): _SaveAndPrintShortcutIntent(),
        SingleActivator(LogicalKeyboardKey.keyN, control: true):
            _ClearSaleShortcutIntent(),
        SingleActivator(LogicalKeyboardKey.escape): _ClearSaleShortcutIntent(),
      },
      child: Actions(
        actions: <Type, Action<Intent>>{
          _FocusSearchIntent: CallbackAction<_FocusSearchIntent>(
            onInvoke: (_) {
              onFocusSearch();
              return null;
            },
          ),
          _SaveSaleShortcutIntent: CallbackAction<_SaveSaleShortcutIntent>(
            onInvoke: (_) {
              if (canSave) onSave();
              return null;
            },
          ),
          _SaveAndPrintShortcutIntent:
              CallbackAction<_SaveAndPrintShortcutIntent>(
                onInvoke: (_) {
                  if (canSave) onSaveAndPrint();
                  return null;
                },
              ),
          _ClearSaleShortcutIntent: CallbackAction<_ClearSaleShortcutIntent>(
            onInvoke: (_) {
              onClear();
              return null;
            },
          ),
        },
        child: child,
      ),
    );
  }
}

/// Compact `PopupMenuButton` picking between A4 invoice and Receipt format.
class PrintKindMenuButton extends StatelessWidget {
  const PrintKindMenuButton({
    required this.label,
    required this.icon,
    required this.onSelected,
    super.key,
  });

  final String label;
  final IconData icon;
  final ValueChanged<PrintKind> onSelected;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return PopupMenuButton<PrintKind>(
      tooltip: label,
      onSelected: onSelected,
      itemBuilder: (BuildContext _) => <PopupMenuEntry<PrintKind>>[
        PopupMenuItem<PrintKind>(
          value: PrintKind.a4,
          child: Text(l10n.printFormatA4),
        ),
        PopupMenuItem<PrintKind>(
          value: PrintKind.receipt,
          child: Text(l10n.printFormatReceipt),
        ),
      ],
      child: IgnorePointer(
        child: OutlinedButton.icon(
          onPressed: () {},
          icon: Icon(icon, size: 18),
          label: Text(label),
        ),
      ),
    );
  }
}

/// Prints [invoiceId] in [kind] format; returns `true` on success.
Future<void> printSalesInvoiceDirect(
  BuildContext context,
  WidgetRef ref, {
  required int invoiceId,
  required PrintKind kind,
}) async {
  final AppLocalizations l10n = AppLocalizations.of(context);
  try {
    await ref.read(printServiceProvider).printInvoice(invoiceId, kind);
    if (context.mounted) {
      showAppToast(context, l10n.printSent);
    }
  } on AppException catch (e) {
    if (context.mounted) {
      showAppToast(context, localizedMessage(l10n, e), isError: true);
    }
  } catch (e, st) {
    AppLogger.error(
      'sales',
      'Direct invoice print failed id=$invoiceId',
      e,
      st,
    );
    if (context.mounted) {
      showAppToast(context, l10n.errUnexpected, isError: true);
    }
  }
}

/// Opens [PrintPreviewDialog] for [invoiceId] (`invoiceNo`) in [kind] (`a4` or `receipt`).
Future<void> openInvoicePrintPreview(
  BuildContext context,
  WidgetRef ref, {
  required int invoiceId,
  required String invoiceNo,
  required PrintKind kind,
}) async {
  final SettingsService settings = ref.read(settingsServiceProvider);
  final PrintService prints = ref.read(printServiceProvider);
  final String printerKey = kind == PrintKind.a4
      ? 'default_invoice_printer'
      : 'default_receipt_printer';
  final String printerName = await settings.getString(printerKey);
  final PdfPageFormat format = kind == PrintKind.a4
      ? PdfPageFormat.a4
      : receiptPageFormat(await settings.getInt('receipt_width_mm'));
  if (!context.mounted) return;
  final String safeNo = invoiceNo.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
  await PrintPreviewDialog.show(
    context,
    title: invoiceNo,
    suggestedFileName: '${safeNo}_${kind.name}.pdf',
    printerName: printerName,
    format: format,
    build: () => kind == PrintKind.a4
        ? prints.buildInvoiceA4(invoiceId)
        : prints.buildReceipt(invoiceId),
  );
}

/// Prints a freshly saved [invoiceId] (`invoiceNo`), showing a Retry/Close dialog on failure.
Future<void> printSavedSalesInvoiceWithRetry(
  BuildContext context,
  WidgetRef ref, {
  required int invoiceId,
  required String invoiceNo,
  required PrintKind kind,
}) async {
  final AppLocalizations l10n = AppLocalizations.of(context);
  final PrintService prints = ref.read(printServiceProvider);

  while (true) {
    try {
      await prints.printInvoice(invoiceId, kind);
      if (context.mounted) {
        showAppToast(context, l10n.salesSavedWithNo(invoiceNo));
      }
      return;
    } catch (e, st) {
      if (e is! AppException) {
        AppLogger.error('sales', 'Save & Print failed id=$invoiceId', e, st);
      }
      if (!context.mounted) return;
      final String reason = e is AppException
          ? localizedMessage(l10n, e)
          : l10n.errUnexpected;
      final bool? retry = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext dlgContext) => AlertDialog(
          title: Text(l10n.printSavedButPrintFailedTitle),
          content: Text(l10n.printSavedButPrintFailedBody(invoiceNo, reason)),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dlgContext).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dlgContext).pop(true),
              child: Text(l10n.printRetry),
            ),
          ],
        ),
      );
      if (retry != true) {
        return;
      }
    }
  }
}
