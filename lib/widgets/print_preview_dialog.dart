import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import '../core/errors/app_exception.dart';
import '../core/errors/app_messages.dart';
import '../core/l10n/app_localizations.dart';
import '../core/logging/app_logger.dart';
import '../services/print_service.dart';
import 'app_toast.dart';
import 'confirm_dialog.dart';

/// Signature for building the scrollable PDF preview widget inside [PrintPreviewDialog].
typedef PdfPreviewWidgetBuilder = Widget Function(
  Future<Uint8List> Function() buildPdf,
);

/// Overridable provider so widget tests can stub `PdfPreview` without PDFium native threads.
final Provider<PdfPreviewWidgetBuilder> pdfPreviewBuilderProvider =
    Provider<PdfPreviewWidgetBuilder>(
      (Ref ref) =>
          (Future<Uint8List> Function() buildPdf) => PdfPreview(
            build: (PdfPageFormat _) => buildPdf(),
            useActions: false,
            canChangePageFormat: false,
            canChangeOrientation: false,
            canDebug: false,
          ),
    );

/// Modal PDF preview dialog with Print, Save as PDF, and Close actions.
class PrintPreviewDialog extends ConsumerStatefulWidget {
  const PrintPreviewDialog({
    required this.buildPdf,
    required this.title,
    required this.suggestedFileName,
    this.printerName,
    this.format,
    super.key,
  });

  final Future<Uint8List> Function() buildPdf;
  final String title;
  final String suggestedFileName;
  final String? printerName;
  final PdfPageFormat? format;

  /// Opens the print preview modal for [build].
  static Future<void> show(
    BuildContext context, {
    required Future<Uint8List> Function() build,
    required String title,
    required String suggestedFileName,
    String? printerName,
    PdfPageFormat? format,
  }) {
    return showDialog<void>(
      context: context,
      builder: (BuildContext _) => PrintPreviewDialog(
        buildPdf: build,
        title: title,
        suggestedFileName: suggestedFileName,
        printerName: printerName,
        format: format,
      ),
    );
  }

  @override
  ConsumerState<PrintPreviewDialog> createState() => _PrintPreviewDialogState();
}

class _PrintPreviewDialogState extends ConsumerState<PrintPreviewDialog> {
  late final Future<Uint8List> _bytesFuture;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _bytesFuture = widget.buildPdf();
  }

  Future<void> _onPrint(Uint8List bytes) async {
    if (_busy) return;
    final AppLocalizations l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      await ref
          .read(printServiceProvider)
          .printPdf(
            bytes,
            jobName: widget.title,
            printerName: widget.printerName,
            format: widget.format,
          );
      if (mounted) {
        showAppToast(context, l10n.printSent);
      }
    } on AppException catch (e) {
      if (!mounted) return;
      if (e.key == 'errPrinterMissing') {
        final String missingName = e.params['name'] ?? widget.printerName ?? '';
        final bool useDialog = await ConfirmDialog.show(
          context,
          title: l10n.printUseDialogInstead,
          message: l10n.printUseDialogPrompt(missingName),
          confirmLabel: l10n.printUseDialogInstead,
        );
        if (useDialog && mounted) {
          await _printViaDialog(bytes, l10n);
        }
      } else {
        showAppToast(context, localizedMessage(l10n, e), isError: true);
      }
    } catch (e, st) {
      AppLogger.error('print', 'Unexpected print preview error', e, st);
      if (mounted) {
        showAppToast(context, l10n.errUnexpected, isError: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _printViaDialog(Uint8List bytes, AppLocalizations l10n) async {
    try {
      await ref
          .read(printServiceProvider)
          .printPdf(
            bytes,
            jobName: widget.title,
            printerName: '',
            format: widget.format,
          );
      if (mounted) {
        showAppToast(context, l10n.printSent);
      }
    } on AppException catch (e) {
      if (mounted) {
        showAppToast(context, localizedMessage(l10n, e), isError: true);
      }
    } catch (e, st) {
      AppLogger.error('print', 'Dialog fallback print failed', e, st);
      if (mounted) {
        showAppToast(context, l10n.errUnexpected, isError: true);
      }
    }
  }

  Future<void> _onSavePdf(Uint8List bytes) async {
    if (_busy) return;
    final AppLocalizations l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final File? file = await ref
          .read(printServiceProvider)
          .savePdf(bytes, widget.suggestedFileName);
      if (!mounted || file == null) return;
      showAppToast(context, l10n.printPdfSaved(p.basename(file.path)));
    } on AppException catch (e) {
      if (mounted) {
        showAppToast(context, localizedMessage(l10n, e), isError: true);
      }
    } catch (e, st) {
      AppLogger.error('print', 'Save PDF failed in preview dialog', e, st);
      if (mounted) {
        showAppToast(context, l10n.errUnexpected, isError: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final PdfPreviewWidgetBuilder previewBuilder = ref.watch(
      pdfPreviewBuilderProvider,
    );

    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960, maxHeight: 700),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FutureBuilder<Uint8List>(
            future: _bytesFuture,
            builder: (BuildContext context, AsyncSnapshot<Uint8List> snap) {
              final Uint8List? bytes = snap.data;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          widget.title,
                          style: Theme.of(context).textTheme.titleLarge,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        tooltip: l10n.cancel,
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: _buildBody(context, l10n, snap, previewBuilder),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: <Widget>[
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => Navigator.of(context).pop(),
                        child: Text(l10n.cancel),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: !_busy && bytes != null
                            ? () => _onSavePdf(bytes)
                            : null,
                        icon: const Icon(Icons.save_alt, size: 18),
                        label: Text(l10n.printSaveAsPdfBtn),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        onPressed: !_busy && bytes != null
                            ? () => _onPrint(bytes)
                            : null,
                        icon: const Icon(Icons.print_outlined, size: 18),
                        label: Text(l10n.printPrintBtn),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    AppLocalizations l10n,
    AsyncSnapshot<Uint8List> snap,
    PdfPreviewWidgetBuilder previewBuilder,
  ) {
    if (snap.connectionState != ConnectionState.done) {
      return const Center(child: CircularProgressIndicator());
    }
    if (snap.hasError || snap.data == null) {
      final Object? err = snap.error;
      final String msg = err is AppException
          ? localizedMessage(l10n, err)
          : l10n.errUnexpected;
      return Center(
        child: Text(
          msg,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
      );
    }
    final Uint8List data = snap.data!;
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(6),
      ),
      child: previewBuilder(() async => data),
    );
  }
}
