import 'dart:typed_data';

import 'package:axial_billing/services/print/printer_gateway.dart';
import 'package:pdf/pdf.dart';

/// Recorded call emitted by [FakePrinterGateway].
class RecordedPrintCall {
  const RecordedPrintCall({
    required this.kind,
    required this.jobName,
    required this.bytes,
    this.printerName,
    this.format,
  });

  final String kind; // 'direct' or 'dialog'
  final String? printerName;
  final String jobName;
  final Uint8List bytes;
  final PdfPageFormat? format;
}

/// Deterministic in-memory [PrinterGateway] for unit and widget tests.
class FakePrinterGateway implements PrinterGateway {
  FakePrinterGateway({
    this.printers = const <String>['HP LaserJet', 'EPSON TM-T82'],
    this.offlinePrinters = const <String>{},
    this.directResult = true,
    this.errorToThrow,
  });

  List<String> printers;
  Set<String> offlinePrinters;
  bool directResult;
  Object? errorToThrow;
  final List<RecordedPrintCall> calls = <RecordedPrintCall>[];

  @override
  Future<List<String>> listPrinters() async {
    if (errorToThrow != null) throw errorToThrow!;
    return List<String>.from(printers);
  }

  @override
  Future<List<PrinterInfo>> listPrinterInfo() async {
    if (errorToThrow != null) throw errorToThrow!;
    return <PrinterInfo>[
      for (final String name in printers)
        PrinterInfo(name: name, available: !offlinePrinters.contains(name)),
    ];
  }

  @override
  Future<bool> printDirect({
    required String printerName,
    required Uint8List bytes,
    required String jobName,
    PdfPageFormat? format,
  }) async {
    if (errorToThrow != null) throw errorToThrow!;
    calls.add(
      RecordedPrintCall(
        kind: 'direct',
        printerName: printerName,
        jobName: jobName,
        bytes: bytes,
        format: format,
      ),
    );
    return directResult;
  }

  @override
  Future<void> showPrintDialog({
    required Uint8List bytes,
    required String jobName,
    PdfPageFormat? format,
  }) async {
    if (errorToThrow != null) throw errorToThrow!;
    calls.add(
      RecordedPrintCall(
        kind: 'dialog',
        jobName: jobName,
        bytes: bytes,
        format: format,
      ),
    );
  }
}
