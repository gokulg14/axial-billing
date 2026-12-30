import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/errors/app_exception.dart';
import '../core/logging/app_logger.dart';
import '../core/pdf/pdf_fonts.dart';
import '../data/database.dart';
import 'print_service.dart';
import 'report_csv.dart';
import 'report_models.dart';
import 'report_pdf_builder.dart';

/// Signature for choosing the target file path during report export (`null` on cancel).
typedef ReportSavePathPicker = Future<String?> Function(
  String suggestedName,
  String extension,
);

/// Maximum number of data rows permitted in a PDF report export.
const int kMaxPdfReportRows = 5000;

/// Exports [ReportTable] to A4 PDF and Excel-ready UTF-8 BOM CSV files.
class ReportExportService {
  ReportExportService({
    ReportSavePathPicker? pickPath,
    Future<pw.ThemeData> Function()? themeLoader,
    this.printService,
  }) : _pickPath = pickPath ?? _defaultPickPath,
       _themeLoader = themeLoader ?? PdfFonts.theme;

  final ReportSavePathPicker _pickPath;
  final Future<pw.ThemeData> Function() _themeLoader;
  final PrintService? printService;

  /// Prompts for destination and writes [table] as A4 landscape PDF; returns `null` if cancelled.
  Future<File?> exportPdf(
    ReportTable table,
    CompanyRow? company,
    String from,
    String to, {
    ReportSavePathPicker? pickPath,
  }) async {
    if (table.rows.length > kMaxPdfReportRows) {
      throw const AppException(
        'Too many rows for a PDF. Use CSV or choose a shorter date range.',
        key: 'errTooManyRowsForPdf',
      );
    }
    try {
      final String suggested = _suggestedFileName(table.id, from, to, 'pdf');
      final String? chosenPath = await (pickPath ?? _pickPath)(
        suggested,
        'pdf',
      );
      if (chosenPath == null || chosenPath.trim().isEmpty) {
        return null;
      }
      final Uint8List bytes;
      if (printService != null) {
        bytes = await printService!.buildReportPdf(table, company, from, to);
      } else {
        final pw.ThemeData theme = await _themeLoader();
        bytes = await buildReportPdf(table, company, from, to, theme);
      }
      final File out = File(chosenPath);
      await out.writeAsBytes(bytes, flush: true);
      AppLogger.info('reports', 'Exported PDF report id=${table.id}');
      return out;
    } on AppException {
      rethrow;
    } catch (e, st) {
      AppLogger.error('reports', 'PDF export failed for ${table.id}', e, st);
      throw const AppException(
        'Could not save the file. Check folder permissions and try again.',
        key: 'errExportFailed',
      );
    }
  }

  /// Prompts for destination and writes [table] as UTF-8 BOM CSV; returns `null` if cancelled.
  Future<File?> exportCsv(
    ReportTable table,
    String from,
    String to, {
    ReportSavePathPicker? pickPath,
  }) async {
    try {
      final String suggested = _suggestedFileName(table.id, from, to, 'csv');
      final String? chosenPath = await (pickPath ?? _pickPath)(
        suggested,
        'csv',
      );
      if (chosenPath == null || chosenPath.trim().isEmpty) {
        return null;
      }
      final String csv = buildReportCsv(table);
      final File out = File(chosenPath);
      await out.writeAsBytes(utf8.encode(csv), flush: true);
      AppLogger.info('reports', 'Exported CSV report id=${table.id}');
      return out;
    } catch (e, st) {
      AppLogger.error('reports', 'CSV export failed for ${table.id}', e, st);
      throw const AppException(
        'Could not save the file. Check folder permissions and try again.',
        key: 'errExportFailed',
      );
    }
  }

  static String _suggestedFileName(
    String id,
    String from,
    String to,
    String ext,
  ) => '${id.replaceAll('-', '_')}_${from}_to_$to.$ext';

  static Future<String?> _defaultPickPath(
    String suggestedName,
    String extension,
  ) async {
    // file_picker 13.4.1 requires bytes on saveFile and writes them on Windows before returning the Uri.
    final Uri? uri = await FilePicker.saveFile(
      dialogTitle: 'Export $suggestedName',
      fileName: suggestedName,
      bytes: Uint8List(0),
      mimeType: extension == 'pdf' ? 'application/pdf' : 'text/csv',
    );
    return uri?.toFilePath();
  }
}

/// Provides the application [ReportExportService].
final Provider<ReportExportService> reportExportServiceProvider =
    Provider<ReportExportService>(
      (Ref ref) =>
          ReportExportService(printService: ref.watch(printServiceProvider)),
    );
