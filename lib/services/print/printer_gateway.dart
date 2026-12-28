import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import '../../core/errors/app_exception.dart';

/// Abstraction over OS printer discovery, direct printing, and native print dialog.
abstract class PrinterGateway {
  /// Returns installed printer names.
  Future<List<String>> listPrinters();

  /// Sends [bytes] directly to [printerName] without a UI dialog; returns whether accepted.
  Future<bool> printDirect({
    required String printerName,
    required Uint8List bytes,
    required String jobName,
    PdfPageFormat? format,
  });

  /// Opens the platform print dialog for [bytes].
  Future<void> showPrintDialog({
    required Uint8List bytes,
    required String jobName,
    PdfPageFormat? format,
  });
}

/// Real Windows/platform implementation backed by `package:printing`.
class PrintingGateway implements PrinterGateway {
  const PrintingGateway();

  @override
  Future<List<String>> listPrinters() async {
    final List<Printer> printers = await Printing.listPrinters();
    return printers
        .where((Printer p) => p.isAvailable)
        .map((Printer p) => p.name)
        .toList();
  }

  @override
  Future<bool> printDirect({
    required String printerName,
    required Uint8List bytes,
    required String jobName,
    PdfPageFormat? format,
  }) async {
    final List<Printer> printers = await Printing.listPrinters();
    Printer? target;
    for (final Printer p in printers) {
      if (p.isAvailable && p.name == printerName) {
        target = p;
        break;
      }
    }
    if (target == null) {
      throw AppException(
        'Printer $printerName was not found. Choose another printer.',
        key: 'errPrinterMissing',
        params: <String, String>{'name': printerName},
      );
    }
    return Printing.directPrintPdf(
      printer: target,
      name: jobName,
      format: format ?? PdfPageFormat.standard,
      onLayout: (PdfPageFormat _) async => bytes,
    );
  }

  @override
  Future<void> showPrintDialog({
    required Uint8List bytes,
    required String jobName,
    PdfPageFormat? format,
  }) async {
    await Printing.layoutPdf(
      name: jobName,
      format: format ?? PdfPageFormat.standard,
      onLayout: (PdfPageFormat _) async => bytes,
    );
  }
}

/// Provides the active [PrinterGateway] (overridable in widget/service tests).
final Provider<PrinterGateway> printerGatewayProvider =
    Provider<PrinterGateway>((Ref ref) => const PrintingGateway());
