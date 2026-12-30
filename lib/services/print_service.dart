import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/errors/app_exception.dart';
import '../core/india/states.dart';
import '../core/pdf/pdf_fonts.dart';
import '../core/pdf/print_strings.dart';
import '../core/session/permission.dart';
import '../core/session/session.dart';
import '../data/database.dart';
import 'company_service.dart';
import 'item_service.dart';
import 'print/invoice_layout.dart';
import 'print/invoice_pdf.dart';
import 'print/label_models.dart';
import 'print/label_pdf.dart';
import 'print/print_dispatcher.dart';
import 'print/print_models.dart';
import 'print/print_samples.dart';
import 'print/printer_gateway.dart';
import 'print/receipt_layout.dart';
import 'print/receipt_pdf.dart';
import 'report_export_service.dart';
import 'report_models.dart';
import 'report_pdf_builder.dart' as report_pdf;
import 'sales_service.dart';
import 'settings_service.dart';

export 'print/label_models.dart';
export 'print/print_models.dart';
export 'print/printer_gateway.dart';

/// Orchestrates PDF generation, Windows spooler printing, and PDF file saving.
class PrintService {
  PrintService(
    this._gateway,
    this._sales,
    this._company,
    this._settings,
    this._items, {
    Future<pw.ThemeData> Function()? themeLoader,
    Future<Uint8List?> Function(String path)? fileBytesLoader,
    ReportSavePathPicker? pickPath,
  }) : _themeLoader = themeLoader ?? PdfFonts.theme,
       _fileBytesLoader = fileBytesLoader ?? defaultImageBytesLoader,
       _pickPath = pickPath ?? defaultPdfSavePicker;

  final PrinterGateway _gateway;
  final SalesService _sales;
  final CompanyService _company;
  final SettingsService _settings;
  final ItemService _items;
  final Future<pw.ThemeData> Function() _themeLoader;
  final Future<Uint8List?> Function(String path) _fileBytesLoader;
  final ReportSavePathPicker _pickPath;

  /// Lists all installed printer names (including offline). Needs [Permission.editSettings].
  Future<List<String>> listPrinters() async {
    Session.requirePermission(Permission.editSettings);
    return _gateway.listPrinters();
  }

  /// Lists installed printers with availability flags. Needs [Permission.editSettings].
  Future<List<PrinterInfo>> listPrinterInfo() async {
    Session.requirePermission(Permission.editSettings);
    return _gateway.listPrinterInfo();
  }

  /// Builds an A4 tax invoice PDF for [invoiceId]. Needs [Permission.viewSalesRegister].
  Future<Uint8List> buildInvoiceA4(int invoiceId) async {
    Session.requirePermission(Permission.viewSalesRegister);
    final InvoiceDetail detail = await _sales.get(invoiceId);
    final CompanyRow company = await _requireCompany();
    final String lang = await _settings.getString('invoice_language');
    final PrintStrings strings = PrintStrings.forLanguage(lang);
    final String companyState =
        kIndianStates[company.stateCode] ?? company.stateCode;
    final InvoiceLayout layout = InvoiceLayoutBuilder.fromDetail(
      detail,
      company,
      companyState,
      strings,
    );
    final String? logoPath = layout.logoPath;
    Uint8List? logoBytes;
    if (logoPath != null && logoPath.trim().isNotEmpty) {
      logoBytes = await _fileBytesLoader(logoPath);
    }
    final pw.ThemeData theme = await _themeLoader();
    return buildInvoiceA4Pdf(layout, theme, logoBytes: logoBytes);
  }

  /// Builds a 58 mm or 80 mm thermal receipt PDF for [invoiceId]. Needs [Permission.viewSalesRegister].
  Future<Uint8List> buildReceipt(int invoiceId) async {
    Session.requirePermission(Permission.viewSalesRegister);
    final InvoiceDetail detail = await _sales.get(invoiceId);
    final CompanyRow company = await _requireCompany();
    final int widthMm = await _settings.getInt('receipt_width_mm');
    final String lang = await _settings.getString('invoice_language');
    final ReceiptLayout layout = ReceiptLayoutBuilder.fromDetail(
      detail,
      company,
      PrintStrings.forLanguage(lang),
      widthMm: widthMm,
    );
    final pw.ThemeData theme = await _themeLoader();
    return buildReceiptPdf(layout, theme);
  }

  /// Builds and sends invoice [invoiceId] to the configured [kind] printer. Needs [Permission.viewSalesRegister].
  Future<void> printInvoice(int invoiceId, PrintKind kind) async {
    Session.requirePermission(Permission.viewSalesRegister);
    if (kind == PrintKind.a4) {
      final Uint8List bytes = await buildInvoiceA4(invoiceId);
      final String printer = await _settings.getString(
        'default_invoice_printer',
      );
      await printPdf(
        bytes,
        jobName: 'Invoice #$invoiceId',
        printerName: printer,
        format: PdfPageFormat.a4,
      );
      return;
    }
    final int widthMm = await _settings.getInt('receipt_width_mm');
    final Uint8List bytes = await buildReceipt(invoiceId);
    final String printer = await _settings.getString('default_receipt_printer');
    await printPdf(
      bytes,
      jobName: 'Receipt #$invoiceId',
      printerName: printer,
      format: receiptPageFormat(widthMm),
    );
  }

  Future<CompanyRow> _requireCompany() async {
    final CompanyRow? company = await _company.get();
    if (!CompanyService.isSetupComplete(company)) {
      throw const AppException(
        'Complete the company setup first.',
        key: 'errCompanySetup',
      );
    }
    return company!;
  }

  /// Builds an A4 landscape PDF for a report [table].
  Future<Uint8List> buildReportPdf(
    ReportTable table,
    CompanyRow? company,
    String from,
    String to,
  ) async {
    final pw.ThemeData theme = await _themeLoader();
    return report_pdf.buildReportPdf(table, company, from, to, theme);
  }

  /// Builds an A4 barcode label sheet PDF and returns skipped item names. Needs [Permission.editItems].
  Future<LabelBuildResult> buildLabelSheet(
    List<LabelRequest> requests,
    LabelLayout layout,
  ) async {
    Session.requirePermission(Permission.editItems);
    validateLabelLayout(layout);
    if (requests.isEmpty) {
      throw const AppException(
        'None of the selected items have a barcode.',
        key: 'errNoBarcodeItems',
      );
    }
    final List<ItemRow> found = await _items.getByIds(
      requests.map((LabelRequest r) => r.itemId).toList(),
    );
    final Map<int, ItemRow> byId = <int, ItemRow>{
      for (final ItemRow item in found) item.id: item,
    };
    final List<ResolvedLabelItem> resolved = <ResolvedLabelItem>[];
    for (final LabelRequest req in requests) {
      final ItemRow? item = byId[req.itemId];
      if (item == null) {
        throw const AppException('Item not found.', key: 'errItemNotFound');
      }
      resolved.add((item: item, copies: req.copies, useMrp: req.useMrp));
    }
    final pw.ThemeData theme = await _themeLoader();
    return buildLabelSheetPdf(entries: resolved, layout: layout, theme: theme);
  }

  /// Builds and sends barcode labels to the configured label printer. Needs [Permission.editItems].
  Future<List<String>> printLabels(
    List<LabelRequest> requests,
    LabelLayout layout,
  ) async {
    Session.requirePermission(Permission.editItems);
    final LabelBuildResult result = await buildLabelSheet(requests, layout);
    final String printer = await _settings.getString('default_label_printer');
    await printPdf(
      result.bytes,
      jobName: 'Barcode Labels',
      printerName: printer,
      format: PdfPageFormat.a4,
    );
    return result.skippedItemNames;
  }

  /// Sends pre-built PDF [bytes] to [printerName], or opens the print dialog when empty.
  Future<void> printPdf(
    Uint8List bytes, {
    required String jobName,
    String? printerName,
    PdfPageFormat? format,
  }) async {
    Session.requireUser();
    await dispatchPrintPdf(
      _gateway,
      bytes,
      jobName: jobName,
      printerName: printerName,
      format: format,
    );
  }

  /// Prints a report table using the configured invoice printer (or dialog when empty).
  Future<void> printReport(ReportTable table, String from, String to) async {
    _requireReportPermission(table.id);
    if (table.rows.length > kMaxPdfReportRows) {
      throw const AppException(
        'Too many rows for a PDF. Use CSV or choose a shorter date range.',
        key: 'errTooManyRowsForPdf',
      );
    }
    final CompanyRow? company = await _company.get();
    final Uint8List bytes = await buildReportPdf(table, company, from, to);
    final String printer = await _settings.getString('default_invoice_printer');
    await printPdf(
      bytes,
      jobName: table.title,
      printerName: printer,
      format: PdfPageFormat.a4.landscape,
    );
  }

  /// Builds and sends a one-page sample print (`a4`, `receipt`, or `label`). Needs [Permission.editSettings].
  Future<void> testPrint(String printerName, String kind) async {
    Session.requirePermission(Permission.editSettings);
    final pw.ThemeData theme = await _themeLoader();
    final int receiptWidthMm = await _settings.getInt('receipt_width_mm');
    final ({Uint8List bytes, PdfPageFormat format}) sample =
        await buildTestSamplePdf(kind, theme, receiptWidthMm: receiptWidthMm);
    await printPdf(
      sample.bytes,
      jobName: 'AXIAL Test ($kind)',
      printerName: printerName,
      format: sample.format,
    );
  }

  /// Prompts for a destination path and writes PDF [bytes] to disk (`null` if cancelled).
  Future<File?> savePdf(
    Uint8List bytes,
    String suggestedName, {
    ReportSavePathPicker? pickPath,
  }) async {
    Session.requireUser();
    return writeSavedPdfFile(bytes, suggestedName, pickPath ?? _pickPath);
  }

  void _requireReportPermission(String reportId) {
    switch (reportId) {
      case 'sales-register':
        Session.requirePermission(Permission.viewSalesRegister);
      case 'purchase-register':
        Session.requirePermission(Permission.viewPurchaseRegister);
      default:
        Session.requirePermission(Permission.viewGstReports);
    }
  }
}

/// Provides the application [PrintService].
final Provider<PrintService> printServiceProvider = Provider<PrintService>(
  (Ref ref) => PrintService(
    ref.watch(printerGatewayProvider),
    ref.watch(salesServiceProvider),
    ref.watch(companyServiceProvider),
    ref.watch(settingsServiceProvider),
    ref.watch(itemServiceProvider),
  ),
);
