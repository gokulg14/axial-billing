import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:pdf/pdf.dart';

import '../../core/errors/app_exception.dart';
import '../../core/logging/app_logger.dart';
import '../report_export_service.dart';
import 'printer_gateway.dart';

/// Dispatches [bytes] through [gateway] to [printerName] or opens the print dialog.
Future<void> dispatchPrintPdf(
  PrinterGateway gateway,
  Uint8List bytes, {
  required String jobName,
  String? printerName,
  PdfPageFormat? format,
}) async {
  final String target = (printerName ?? '').trim();
  if (target.isEmpty) {
    await runPrintOp(
      jobName,
      () => gateway.showPrintDialog(
        bytes: bytes,
        jobName: jobName,
        format: format,
      ),
    );
    return;
  }

  final List<PrinterInfo> installed = await runPrintOp(
    jobName,
    gateway.listPrinterInfo,
  );
  final List<PrinterInfo> matching = installed
      .where((PrinterInfo info) => info.name == target)
      .toList();
  if (matching.isEmpty) {
    throw AppException(
      'Printer $target was not found. Choose another printer.',
      key: 'errPrinterMissing',
      params: <String, String>{'name': target},
    );
  }
  if (!matching.any((PrinterInfo info) => info.available)) {
    throw AppException(
      'Printer $target is offline or not ready.',
      key: 'errPrinterOffline',
      params: <String, String>{'name': target},
    );
  }

  final bool ok = await runPrintOp(
    jobName,
    () => gateway.printDirect(
      printerName: target,
      bytes: bytes,
      jobName: jobName,
      format: format,
    ),
  );
  if (!ok) {
    throw const AppException(
      'Printing failed: Printer rejected the print job.',
      key: 'errPrintFailed',
      params: <String, String>{'reason': 'Printer rejected the print job'},
    );
  }
}

/// Prompts for destination and writes [bytes] to disk (`null` if cancelled).
Future<File?> writeSavedPdfFile(
  Uint8List bytes,
  String suggestedName,
  ReportSavePathPicker pickPath,
) async {
  try {
    final String? chosenPath = await pickPath(suggestedName, 'pdf');
    if (chosenPath == null || chosenPath.trim().isEmpty) {
      return null;
    }
    final File out = File(chosenPath);
    await out.writeAsBytes(bytes, flush: true);
    AppLogger.info('print', 'Saved PDF file $suggestedName');
    return out;
  } on AppException {
    rethrow;
  } catch (e, st) {
    AppLogger.error('print', 'Saving PDF $suggestedName failed', e, st);
    throw const AppException(
      'Could not save the file. Check folder permissions and try again.',
      key: 'errExportFailed',
    );
  }
}

/// Wraps a gateway call and translates unexpected errors into `errPrintFailed`.
Future<T> runPrintOp<T>(String jobName, Future<T> Function() op) async {
  try {
    return await op();
  } on AppException {
    rethrow;
  } catch (e, st) {
    AppLogger.error('print', 'Print operation failed ($jobName)', e, st);
    final String reason = e.toString().trim().isEmpty
        ? 'Unknown printer error'
        : e.toString().trim();
    throw AppException(
      'Printing failed: $reason',
      key: 'errPrintFailed',
      params: <String, String>{'reason': reason},
    );
  }
}

/// Default loader for company logos (`<= 1 MB`, returns `null` when missing).
Future<Uint8List?> defaultImageBytesLoader(String path) async {
  final File f = File(path);
  if (!await f.exists()) {
    return null;
  }
  final int size = await f.length();
  if (size <= 0 || size > 1024 * 1024) {
    return null;
  }
  return f.readAsBytes();
}

/// Default file save picker using `file_picker` 13 static API.
Future<String?> defaultPdfSavePicker(
  String suggestedName,
  String extension,
) async {
  final Uri? uri = await FilePicker.saveFile(
    dialogTitle: 'Save $suggestedName',
    fileName: suggestedName,
    bytes: Uint8List(0),
    mimeType: 'application/pdf',
  );
  return uri?.toFilePath();
}
