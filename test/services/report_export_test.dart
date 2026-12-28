import 'dart:convert';
import 'dart:io';

import 'package:axial_billing/core/errors/app_exception.dart';
import 'package:axial_billing/core/pdf/pdf_fonts.dart';
import 'package:axial_billing/data/database.dart';
import 'package:axial_billing/services/report_csv.dart';
import 'package:axial_billing/services/report_export_service.dart';
import 'package:axial_billing/services/report_models.dart';
import 'package:axial_billing/services/report_pdf_builder.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pdf/widgets.dart' as pw;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const CompanyRow company = CompanyRow(
    id: 1,
    name: 'Test Shop',
    address: 'MG Road, Kochi',
    phone: '',
    email: '',
    gstin: '32AAAAA0000A1Z5',
    stateCode: '32',
    stateName: 'Kerala',
    logoPath: null,
    invoiceFooter: '',
    appName: 'AXIAL',
    appLogoPath: null,
  );

  ReportTable fixtureSalesRegister() => const ReportTable(
    id: 'sales-register',
    title: 'Sales Register',
    titleKey: 'reportsSalesRegister',
    columns: kSalesRegisterColumns,
    rows: <List<Object?>>[
      <Object?>[
        '2026-11-10',
        'INV/2026-27/0001',
        'Ravi',
        '',
        20000,
        1800,
        1800,
        0,
        23600,
      ],
      <Object?>[
        '2026-11-15',
        'INV/2026-27/0002',
        'Meera Traders',
        '33AAAAA0000A1Z5',
        10000,
        0,
        0,
        1800,
        11800,
      ],
    ],
    totals: <Object?>['Total', '', '', '', 30000, 1800, 1800, 1800, 35400],
  );

  test('buildReportCsv starts with BOM, uses CRLF, plain amounts, ISO dates, and Total row', () {
    final String csv = buildReportCsv(fixtureSalesRegister());
    expect(csv.startsWith('\uFEFF'), isTrue);
    final List<int> encoded = utf8.encode(csv);
    expect(encoded.sublist(0, 3), <int>[0xEF, 0xBB, 0xBF]);

    final List<String> lines = csv.substring(1).split('\r\n');
    expect(lines.last, isEmpty);
    lines.removeLast();
    expect(lines, hasLength(4));
    expect(
      lines[0],
      'Date,Invoice no,Customer,GSTIN,Taxable,CGST,SGST,IGST,Total',
    );
    expect(
      lines[1],
      '2026-11-10,INV/2026-27/0001,Ravi,,200.00,18.00,18.00,0.00,236.00',
    );
    expect(
      lines[2],
      '2026-11-15,INV/2026-27/0002,Meera Traders,33AAAAA0000A1Z5,100.00,0.00,0.00,18.00,118.00',
    );
    expect(lines[3], 'Total,,,,300.00,18.00,18.00,18.00,354.00');
  });

  test('buildReportPdf loads real bundled fonts, creates valid PDF with Malayalam text and multi-page pagination', () async {
    final pw.ThemeData theme = await PdfFonts.theme(
      loader: (String assetPath) async {
        final Uint8List bytes = await File(assetPath).readAsBytes();
        return ByteData.sublistView(bytes);
      },
    );

    // Malayalam item names inside HSN summary table build cleanly.
    const ReportTable mlTable = ReportTable(
      id: 'hsn-summary',
      title: 'HSN Summary',
      titleKey: 'reportsHsnSummary',
      columns: kHsnSummaryColumns,
      rows: <List<Object?>>[
        <Object?>[
          '1234',
          'അരി, പഞ്ചസാര',
          'Kg',
          2500,
          500,
          10000,
          250,
          250,
          0,
          500,
        ],
      ],
      totals: <Object?>['Total', '', '', 2500, null, 10000, 250, 250, 0, 500],
    );
    final Uint8List mlPdf = await buildReportPdf(
      mlTable,
      company,
      '2026-11-01',
      '2026-11-30',
      theme,
    );
    expect(ascii.decode(mlPdf.sublist(0, 5)), '%PDF-');

    // 300-row table produces multiple pages.
    final ReportTable bigTable = ReportTable(
      id: 'sales-register',
      title: 'Sales Register',
      titleKey: 'reportsSalesRegister',
      columns: kSalesRegisterColumns,
      rows: List<List<Object?>>.generate(
        300,
        (int i) => <Object?>[
          '2026-11-10',
          'INV/2026-27/${(i + 1).toString().padLeft(4, '0')}',
          'Customer $i',
          '',
          10000,
          900,
          900,
          0,
          11800,
        ],
      ),
      totals: const <Object?>[
        'Total',
        '',
        '',
        '',
        3000000,
        270000,
        270000,
        0,
        3540000,
      ],
    );
    final Uint8List bigPdf = await buildReportPdf(
      bigTable,
      company,
      '2026-11-01',
      '2026-11-30',
      theme,
    );
    final String rawPdf = latin1.decode(bigPdf);
    final int pageCount = RegExp(r'/Type\s*/Page\b').allMatches(rawPdf).length;
    expect(pageCount, greaterThan(1));
  });

  test('ReportExportService handles cancel, writes PDF/CSV to temp dir with suggested names, and throws errExportFailed on error', () async {
    final Directory tempDir = await Directory.systemTemp.createTemp(
      'axial_export_test_',
    );
    addTearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    final ReportExportService exporter = ReportExportService(
      themeLoader: () => PdfFonts.theme(
        loader: (String assetPath) async {
          final Uint8List bytes = await File(assetPath).readAsBytes();
          return ByteData.sublistView(bytes);
        },
      ),
    );
    final ReportTable table = fixtureSalesRegister();

    // Cancelled picker returns null and writes nothing.
    String? seenName;
    String? seenExt;
    final File? cancelled = await exporter.exportPdf(
      table,
      company,
      '2026-11-01',
      '2026-11-30',
      pickPath: (String name, String ext) async {
        seenName = name;
        seenExt = ext;
        return null;
      },
    );
    expect(cancelled, isNull);
    expect(seenName, 'sales_register_2026-11-01_to_2026-11-30.pdf');
    expect(seenExt, 'pdf');

    // CSV export writes exact BOM + CRLF bytes.
    final File? csvFile = await exporter.exportCsv(
      table,
      '2026-11-01',
      '2026-11-30',
      pickPath: (String name, String ext) async {
        seenName = name;
        seenExt = ext;
        return p.join(tempDir.path, name);
      },
    );
    expect(csvFile, isNotNull);
    expect(seenName, 'sales_register_2026-11-01_to_2026-11-30.csv');
    expect(seenExt, 'csv');
    final Uint8List diskBytes = await csvFile!.readAsBytes();
    expect(diskBytes.sublist(0, 3), <int>[0xEF, 0xBB, 0xBF]);
    expect(diskBytes, utf8.encode(buildReportCsv(table)));

    // Write failure throws errExportFailed.
    await expectLater(
      exporter.exportCsv(
        table,
        '2026-11-01',
        '2026-11-30',
        pickPath: (_, _) async =>
            tempDir.path, // cannot write bytes to a directory path
      ),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errExportFailed',
        ),
      ),
    );
  });

  test('buildReportPdf sets repeat: true on table header row and paginates a 120-row table', () async {
    final pw.TableRow headerRow = buildReportPdfHeaderRow(
      kSalesRegisterColumns,
    );
    expect(headerRow.repeat, isTrue);

    final pw.ThemeData theme = await PdfFonts.theme(
      loader: (String assetPath) async {
        final Uint8List bytes = await File(assetPath).readAsBytes();
        return ByteData.sublistView(bytes);
      },
    );
    final ReportTable table120 = ReportTable(
      id: 'sales-register',
      title: 'Sales Register',
      titleKey: 'reportsSalesRegister',
      columns: kSalesRegisterColumns,
      rows: List<List<Object?>>.generate(
        120,
        (int i) => <Object?>[
          '2026-11-10',
          'INV/2026-27/${(i + 1).toString().padLeft(4, '0')}',
          'Customer $i',
          '',
          10000,
          900,
          900,
          0,
          11800,
        ],
      ),
    );
    final Uint8List pdfBytes = await buildReportPdf(
      table120,
      company,
      '2026-11-01',
      '2026-11-30',
      theme,
    );
    final String rawPdf = latin1.decode(pdfBytes);
    final int pageCount = RegExp(r'/Type\s*/Page\b').allMatches(rawPdf).length;
    expect(pageCount, greaterThan(1));
  });

  test('ReportExportService allows 5000 rows for PDF, refuses 5001 with errTooManyRowsForPdf, and allows 5001 for CSV', () async {
    final Directory tempDir = await Directory.systemTemp.createTemp(
      'axial_export_limit_',
    );
    addTearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    List<Object?> makeRow(int i) => <Object?>[
      '2026-11-10',
      'INV/2026-27/${(i + 1).toString().padLeft(4, '0')}',
      'Customer $i',
      '',
      10000,
      900,
      900,
      0,
      11800,
    ];

    final ReportTable table5000 = ReportTable(
      id: 'sales-register',
      title: 'Sales Register',
      titleKey: 'reportsSalesRegister',
      columns: kSalesRegisterColumns,
      rows: List<List<Object?>>.generate(5000, makeRow),
    );
    final ReportTable table5001 = ReportTable(
      id: 'sales-register',
      title: 'Sales Register',
      titleKey: 'reportsSalesRegister',
      columns: kSalesRegisterColumns,
      rows: List<List<Object?>>.generate(5001, makeRow),
    );

    final ReportExportService exporter = ReportExportService(
      themeLoader: () => PdfFonts.theme(
        loader: (String assetPath) async {
          final Uint8List bytes = await File(assetPath).readAsBytes();
          return ByteData.sublistView(bytes);
        },
      ),
    );

    // 5000 rows passes the limit check (cancelling picker cleanly returns null without throwing).
    final File? allowed = await exporter.exportPdf(
      table5000,
      company,
      '2026-11-01',
      '2026-11-30',
      pickPath: (_, _) async => null,
    );
    expect(allowed, isNull);

    // 5001 rows throws errTooManyRowsForPdf immediately.
    await expectLater(
      exporter.exportPdf(
        table5001,
        company,
        '2026-11-01',
        '2026-11-30',
        pickPath: (String name, _) async => p.join(tempDir.path, name),
      ),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errTooManyRowsForPdf',
        ),
      ),
    );

    // CSV export has no row limit and still succeeds for 5001 rows.
    final File? csvOut = await exporter.exportCsv(
      table5001,
      '2026-11-01',
      '2026-11-30',
      pickPath: (String name, _) async => p.join(tempDir.path, name),
    );
    expect(csvOut, isNotNull);
    expect(await csvOut!.exists(), isTrue);
  });
}
