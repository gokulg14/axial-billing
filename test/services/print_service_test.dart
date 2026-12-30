import 'dart:convert';
import 'dart:io';

import 'package:axial_billing/core/errors/app_exception.dart';
import 'package:axial_billing/core/logging/app_logger.dart';
import 'package:axial_billing/core/pdf/pdf_fonts.dart';
import 'package:axial_billing/core/providers/clock_provider.dart';
import 'package:axial_billing/core/session/app_user.dart';
import 'package:axial_billing/core/session/role.dart';
import 'package:axial_billing/core/session/session.dart';
import 'package:axial_billing/data/database.dart';
import 'package:axial_billing/data/providers.dart';
import 'package:axial_billing/services/auth_service.dart';
import 'package:axial_billing/services/company_service.dart';
import 'package:axial_billing/services/item_service.dart';
import 'package:axial_billing/services/party_service.dart';
import 'package:axial_billing/services/password_hasher.dart';
import 'package:axial_billing/services/print_service.dart';
import 'package:axial_billing/services/report_models.dart';
import 'package:axial_billing/services/sales_service.dart';
import 'package:axial_billing/services/settings_service.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pdf/pdf.dart';

import '../helpers/fake_printer_gateway.dart';

void main() {
  const AppUser adminUser = AppUser(
    id: 1,
    username: 'admin',
    fullName: 'Shop Admin',
    role: Role.admin,
    mustChangePassword: false,
  );
  const AppUser staffUser = AppUser(
    id: 2,
    username: 'cashier',
    fullName: 'Cashier',
    role: Role.user,
    mustChangePassword: false,
  );

  late AppDatabase db;
  late FakePrinterGateway gateway;
  late ProviderContainer container;
  late PrintService service;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    gateway = FakePrinterGateway();
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        printerGatewayProvider.overrideWithValue(gateway),
      ],
    );
    Session.current = adminUser;
    service = PrintService(
      gateway,
      container.read(salesServiceProvider),
      container.read(companyServiceProvider),
      container.read(settingsServiceProvider),
      container.read(itemServiceProvider),
      themeLoader: () => PdfFonts.theme(
        loader: (String assetPath) async {
          final Uint8List bytes = await File(assetPath).readAsBytes();
          return ByteData.sublistView(bytes);
        },
      ),
    );
  });

  tearDown(() async {
    Session.current = null;
    container.dispose();
    await db.close();
  });

  test('listPrinters and listPrinterInfo include offline printers and require Permission.editSettings', () async {
    gateway.printers = <String>['HP LaserJet', 'EPSON TM-T82', 'Canon Offline'];
    gateway.offlinePrinters = <String>{'Canon Offline'};

    expect(await service.listPrinters(), <String>[
      'HP LaserJet',
      'EPSON TM-T82',
      'Canon Offline',
    ]);
    final List<PrinterInfo> infos = await service.listPrinterInfo();
    expect(
      infos.map((PrinterInfo p) => (p.name, p.available)).toList(),
      <(String, bool)>[
        ('HP LaserJet', true),
        ('EPSON TM-T82', true),
        ('Canon Offline', false),
      ],
    );

    Session.current = staffUser;
    await expectLater(
      service.listPrinters(),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errNotAllowed',
        ),
      ),
    );
    await expectLater(
      service.listPrinterInfo(),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errNotAllowed',
        ),
      ),
    );
  });

  test('printPdf handles empty name, installed name, offline printer, missing printer, false result, and logs thrown exception', () async {
    final Directory logDir = await Directory.systemTemp.createTemp(
      'axial_print_log_',
    );
    AppLogger.init(logDir);
    addTearDown(() async {
      AppLogger.reset();
      if (await logDir.exists()) {
        await logDir.delete(recursive: true);
      }
    });

    final Uint8List dummyPdf = Uint8List.fromList(<int>[1, 2, 3]);

    // Empty printer name opens dialog.
    await service.printPdf(dummyPdf, jobName: 'Job 1', printerName: '  ');
    expect(gateway.calls.single.kind, 'dialog');
    expect(gateway.calls.single.jobName, 'Job 1');

    // Installed available printer calls printDirect.
    gateway.calls.clear();
    await service.printPdf(
      dummyPdf,
      jobName: 'Job 2',
      printerName: 'HP LaserJet',
      format: PdfPageFormat.a4,
    );
    expect(gateway.calls.single.kind, 'direct');
    expect(gateway.calls.single.printerName, 'HP LaserJet');
    expect(gateway.calls.single.format, PdfPageFormat.a4);

    // Installed but offline printer throws errPrinterOffline without calling printDirect.
    gateway.calls.clear();
    gateway.printers = <String>['HP LaserJet', 'EPSON TM-T82', 'Canon Offline'];
    gateway.offlinePrinters = <String>{'Canon Offline'};
    await expectLater(
      service.printPdf(
        dummyPdf,
        jobName: 'Job Offline',
        printerName: 'Canon Offline',
      ),
      throwsA(
        isA<AppException>()
            .having((AppException e) => e.key, 'key', 'errPrinterOffline')
            .having(
              (AppException e) => e.params['name'],
              'name',
              'Canon Offline',
            ),
      ),
    );
    expect(gateway.calls, isEmpty);

    // Missing printer throws errPrinterMissing with printer name.
    await expectLater(
      service.printPdf(dummyPdf, jobName: 'Job 3', printerName: 'Canon G2010'),
      throwsA(
        isA<AppException>()
            .having((AppException e) => e.key, 'key', 'errPrinterMissing')
            .having(
              (AppException e) => e.params['name'],
              'name',
              'Canon G2010',
            ),
      ),
    );

    // printDirect returning false throws errPrintFailed.
    gateway.directResult = false;
    await expectLater(
      service.printPdf(dummyPdf, jobName: 'Job 4', printerName: 'HP LaserJet'),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errPrintFailed',
        ),
      ),
    );

    // Gateway throwing exception logs error and throws errPrintFailed.
    gateway.directResult = true;
    gateway.errorToThrow = StateError('Spooler offline');
    await expectLater(
      service.printPdf(dummyPdf, jobName: 'Job 5', printerName: 'HP LaserJet'),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errPrintFailed',
        ),
      ),
    );
    final String logText = await File(p.join(logDir.path, 'app.log'))
        .readAsString();
    expect(logText, contains('[ERROR] print: Print operation failed (Job 5)'));
    expect(logText, contains('Spooler offline'));
  });

  test('testPrint enforces Permission.editSettings and sends valid %PDF- bytes for a4, receipt, and label', () async {
    for (final String kind in <String>['a4', 'receipt', 'label']) {
      gateway.calls.clear();
      await service.testPrint('HP LaserJet', kind);
      expect(gateway.calls, hasLength(1));
      expect(ascii.decode(gateway.calls.single.bytes.sublist(0, 5)), '%PDF-');
    }

    Session.current = staffUser;
    await expectLater(
      service.testPrint('HP LaserJet', 'a4'),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errNotAllowed',
        ),
      ),
    );
  });

  test(
    'savePdf returns null on cancel and writes bytes cleanly to temp path',
    () async {
      final Directory tempDir = await Directory.systemTemp.createTemp(
        'axial_save_pdf_',
      );
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final Uint8List pdfBytes = Uint8List.fromList(utf8.encode('%PDF-1.4\n'));
      final File? cancelled = await service.savePdf(
        pdfBytes,
        'invoice.pdf',
        pickPath: (_, _) async => null,
      );
      expect(cancelled, isNull);

      final File? saved = await service.savePdf(
        pdfBytes,
        'invoice.pdf',
        pickPath: (String name, _) async => p.join(tempDir.path, name),
      );
      expect(saved, isNotNull);
      expect(await saved!.readAsBytes(), pdfBytes);
    },
  );

  test('enforces role permissions across all PrintService methods', () async {
    const AppUser ownerUser = AppUser(
      id: 3,
      username: 'owner',
      fullName: 'Owner',
      role: Role.owner,
      mustChangePassword: false,
    );
    final DateTime fixedClock = DateTime(2026, 11, 23, 10, 0);
    final ProviderContainer scoped = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => fixedClock),
        printerGatewayProvider.overrideWithValue(gateway),
        passwordHasherProvider.overrideWithValue(
          const PasswordHasher(iterations: 10, useIsolate: false),
        ),
      ],
    );
    addTearDown(scoped.dispose);

    await scoped
        .read(authServiceProvider)
        .createFirstAdmin('admin', 'Admin', 'AdminPass@1');
    Session.current = adminUser;
    await scoped
        .read(companyServiceProvider)
        .save(
          const CompanyRow(
            id: 1,
            name: 'Test Shop',
            address: 'Kochi',
            phone: '',
            email: '',
            gstin: '32AAAAA0000A1Z5',
            stateCode: '32',
            stateName: 'Kerala',
            logoPath: null,
            invoiceFooter: '',
            appName: 'AXIAL',
            appLogoPath: null,
          ),
        );
    final ItemRow item = await scoped
        .read(itemServiceProvider)
        .create(
          const ItemInput(
            name: 'T-A',
            hsn: '1234',
            unit: 'Nos',
            purchasePrice: 5000,
            sellingPrice: 10000,
            mrp: 10000,
            taxRateId: 3,
            openingStockMilli: 10000,
          ),
        );
    final PartyRow walkIn = await scoped.read(partyServiceProvider).walkIn();
    final SalesInvoiceRow inv = await scoped
        .read(salesServiceProvider)
        .create(
          SalesDraft(
            date: fixedClock,
            partyId: walkIn.id,
            lines: <SalesLineInput>[
              SalesLineInput(itemId: item.id, qtyMilli: 1000, rate: 10000),
            ],
          ),
        );
    final PrintService scopedPrint = PrintService(
      gateway,
      scoped.read(salesServiceProvider),
      scoped.read(companyServiceProvider),
      scoped.read(settingsServiceProvider),
      scoped.read(itemServiceProvider),
      themeLoader: () => PdfFonts.theme(
        loader: (String assetPath) async {
          final Uint8List bytes = await File(assetPath).readAsBytes();
          return ByteData.sublistView(bytes);
        },
      ),
    );
    const LabelLayout layout = LabelLayout(
      columns: 3,
      rows: 8,
      labelWidthMm: 70,
      labelHeightMm: 37,
      marginTopMm: 0,
      marginLeftMm: 0,
      gapXMm: 0,
      gapYMm: 0,
    );
    const ReportTable gstReport = ReportTable(
      id: 'gst-summary',
      title: 'GST Summary',
      titleKey: 'reportsGstSummary',
      columns: kGstSummaryColumns,
      rows: <List<Object?>>[],
    );
    const ReportTable salesReport = ReportTable(
      id: 'sales-register',
      title: 'Sales Register',
      titleKey: 'reportsSalesRegister',
      columns: kSalesRegisterColumns,
      rows: <List<Object?>>[],
    );

    // Admin and Owner succeed on every PrintService method.
    for (final AppUser actor in <AppUser>[adminUser, ownerUser]) {
      Session.current = actor;
      await scopedPrint.listPrinters();
      await scopedPrint.listPrinterInfo();
      await scopedPrint.testPrint('HP LaserJet', 'a4');
      await scopedPrint.buildInvoiceA4(inv.id);
      await scopedPrint.buildReceipt(inv.id);
      await scopedPrint.printInvoice(inv.id, PrintKind.a4);
      await scopedPrint.buildLabelSheet(<LabelRequest>[
        LabelRequest(itemId: item.id, copies: 1),
      ], layout);
      await scopedPrint.printLabels(<LabelRequest>[
        LabelRequest(itemId: item.id, copies: 1),
      ], layout);
      await scopedPrint.printReport(gstReport, '2026-11-01', '2026-11-30');
    }

    // User can print invoices and Sales Register, but cannot listPrinters, testPrint, labels, or GST report.
    Session.current = staffUser;
    await scopedPrint.buildInvoiceA4(inv.id);
    await scopedPrint.buildReceipt(inv.id);
    await scopedPrint.printInvoice(inv.id, PrintKind.a4);
    await scopedPrint.printReport(salesReport, '2026-11-01', '2026-11-30');

    for (final Future<Object?> Function() denied
        in <Future<Object?> Function()>[
          () => scopedPrint.listPrinters(),
          () => scopedPrint.listPrinterInfo(),
          () => scopedPrint.testPrint('HP LaserJet', 'a4'),
          () => scopedPrint.buildLabelSheet(<LabelRequest>[
            LabelRequest(itemId: item.id, copies: 1),
          ], layout),
          () => scopedPrint.printLabels(<LabelRequest>[
            LabelRequest(itemId: item.id, copies: 1),
          ], layout),
          () => scopedPrint.printReport(gstReport, '2026-11-01', '2026-11-30'),
        ]) {
      await expectLater(
        denied(),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.key,
            'key',
            'errNotAllowed',
          ),
        ),
      );
    }

    // Null session denied everywhere.
    Session.current = null;
    for (final Future<Object?> Function() denied
        in <Future<Object?> Function()>[
          () => scopedPrint.listPrinters(),
          () => scopedPrint.buildInvoiceA4(inv.id),
          () => scopedPrint.printPdf(Uint8List(0), jobName: 'X'),
          () => scopedPrint.savePdf(Uint8List(0), 'x.pdf'),
        ]) {
      await expectLater(
        denied(),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.key,
            'key',
            'errNotAllowed',
          ),
        ),
      );
    }
  });
}
