import 'dart:convert';
import 'dart:io';

import 'package:axial_billing/core/errors/app_exception.dart';
import 'package:axial_billing/core/pdf/pdf_fonts.dart';
import 'package:axial_billing/core/session/app_user.dart';
import 'package:axial_billing/core/session/role.dart';
import 'package:axial_billing/core/session/session.dart';
import 'package:axial_billing/data/database.dart';
import 'package:axial_billing/data/providers.dart';
import 'package:axial_billing/services/company_service.dart';
import 'package:axial_billing/services/item_service.dart';
import 'package:axial_billing/services/print_service.dart';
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

  test(
    'listPrinters requires Permission.editSettings and returns gateway names',
    () async {
      expect(await service.listPrinters(), <String>[
        'HP LaserJet',
        'EPSON TM-T82',
      ]);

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
    },
  );

  test('printPdf handles empty name, installed name, missing printer, false result, and thrown exception', () async {
    final Uint8List dummyPdf = Uint8List.fromList(<int>[1, 2, 3]);

    // Empty printer name opens dialog.
    await service.printPdf(dummyPdf, jobName: 'Job 1', printerName: '  ');
    expect(gateway.calls.single.kind, 'dialog');
    expect(gateway.calls.single.jobName, 'Job 1');

    // Installed printer calls printDirect.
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
}
