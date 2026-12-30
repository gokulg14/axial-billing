import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import '../../core/errors/app_exception.dart';

/// Availability status of an installed OS printer.
class PrinterInfo {
  const PrinterInfo({required this.name, required this.available});

  final String name;
  final bool available;
}

/// Abstraction over OS printer discovery, direct printing, and native print dialog.
abstract class PrinterGateway {
  /// Returns all installed printer names, including offline ones.
  Future<List<String>> listPrinters();

  /// Returns installed printers with availability flags.
  Future<List<PrinterInfo>> listPrinterInfo();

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
    return printers.map((Printer p) => p.name).toList();
  }

  @override
  Future<List<PrinterInfo>> listPrinterInfo() async {
    final List<Printer> printers = await Printing.listPrinters();
    return printers
        .map((Printer p) => PrinterInfo(name: p.name, available: p.isAvailable))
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
      if (p.name == printerName) {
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
    if (!target.isAvailable) {
      throw AppException(
        'Printer $printerName is offline or not ready.',
        key: 'errPrinterOffline',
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
