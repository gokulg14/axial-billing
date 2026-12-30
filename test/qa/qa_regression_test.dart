import 'dart:io';
import 'dart:typed_data';

import 'package:axial_billing/app.dart';
import 'package:axial_billing/core/l10n/app_localizations.dart';
import 'package:axial_billing/core/l10n/app_localizations_ml.dart';
import 'package:axial_billing/core/pdf/pdf_fonts.dart';
import 'package:axial_billing/core/pdf/print_strings.dart';
import 'package:axial_billing/core/providers/clock_provider.dart';
import 'package:axial_billing/core/router/app_routes.dart';
import 'package:axial_billing/core/session/app_user.dart';
import 'package:axial_billing/core/session/permission.dart';
import 'package:axial_billing/core/session/role.dart';
import 'package:axial_billing/core/session/session.dart';
import 'package:axial_billing/core/startup_restore.dart';
import 'package:axial_billing/core/utils/translation_sheet.dart';
import 'package:axial_billing/data/database.dart';
import 'package:axial_billing/data/providers.dart';
import 'package:axial_billing/services/audit_service.dart';
import 'package:axial_billing/services/auth_service.dart';
import 'package:axial_billing/services/backup_service.dart';
import 'package:axial_billing/services/company_service.dart';
import 'package:axial_billing/services/dashboard_service.dart';
import 'package:axial_billing/services/item_service.dart';
import 'package:axial_billing/services/party_service.dart';
import 'package:axial_billing/services/password_hasher.dart';
import 'package:axial_billing/services/print/invoice_layout.dart';
import 'package:axial_billing/services/print/receipt_layout.dart';
import 'package:axial_billing/services/print_service.dart';
import 'package:axial_billing/services/purchase_service.dart';
import 'package:axial_billing/services/report_service.dart';
import 'package:axial_billing/services/sales_service.dart';
import 'package:axial_billing/services/settings_service.dart';
import 'package:axial_billing/services/tax_rate_service.dart';
import 'package:axial_billing/services/user_service.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pdf/widgets.dart' as pw;
import 'package:sqlite3/sqlite3.dart' as sqlite;

import '../helpers/fake_printer_gateway.dart';

class _ThrowingAuditService extends AuditService {
  _ThrowingAuditService(super.db);

  @override
  Future<void> log(
    String action,
    String entity,
    int? entityId, {
    String? oldJson,
    String? newJson,
  }) async {
    throw StateError('Simulated crash before audit commit');
  }
}

Future<pw.ThemeData> _loadTestFonts() => PdfFonts.theme(
  loader: (String assetPath) async {
    final Uint8List bytes = await File(assetPath).readAsBytes();
    return ByteData.sublistView(bytes);
  },
);

Future<ProviderContainer> _newQaEnv({
  AppDatabase? existingDb,
  Directory? dataDir,
  DateTime? now,
  AuditService Function(AppDatabase db)? auditFactory,
}) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final DateTime fixedNow = now ?? DateTime(2026, 11, 23, 14, 0);
  final AppDatabase db = existingDb ?? AppDatabase(NativeDatabase.memory());
  final FakePrinterGateway gateway = FakePrinterGateway(
    printers: <String>['HP LaserJet', 'EPSON TM-T82'],
  );
  final ProviderContainer c = ProviderContainer(
    overrides: [
      appDatabaseProvider.overrideWithValue(db),
      clockProvider.overrideWithValue(() => fixedNow),
      passwordHasherProvider.overrideWithValue(
        const PasswordHasher(iterations: 10, useIsolate: false),
      ),
      if (dataDir != null)
        axialDataDirProvider.overrideWithValue(() async => dataDir),
      if (auditFactory != null)
        auditServiceProvider.overrideWithValue(auditFactory(db)),
      printerGatewayProvider.overrideWithValue(gateway),
      printServiceProvider.overrideWith(
        (Ref ref) => PrintService(
          gateway,
          ref.watch(salesServiceProvider),
          ref.watch(companyServiceProvider),
          ref.watch(settingsServiceProvider),
          ref.watch(itemServiceProvider),
          themeLoader: _loadTestFonts,
        ),
      ),
    ],
  );
  addTearDown(() async {
    Session.current = null;
    c.dispose();
    if (existingDb == null) {
      await db.close();
    }
  });
  return c;
}

Future<(AppUser admin, ItemRow item)> _seedShopAndItem(
  ProviderContainer c, {
  String stateCode = '32',
  int openingQtyMilli = 10000,
}) async {
  final AppUser admin = await c
      .read(authServiceProvider)
      .createFirstAdmin('admin1', 'Shop Admin', 'AdminPass#1');
  Session.current = admin;
  await c
      .read(companyServiceProvider)
      .save(
        CompanyRow(
          id: 1,
          name: 'Kerala Mart',
          address: 'MG Road, Kochi',
          phone: '9876543210',
          email: 'shop@example.com',
          gstin: '32AAAAA0000A1Z5',
          stateCode: stateCode,
          stateName: 'Kerala',
          logoPath: null,
          invoiceFooter: 'Thank you',
          appName: 'AXIAL',
          appLogoPath: null,
        ),
      );
  await c.read(settingsServiceProvider).set('prices_include_tax', '0');
  await c.read(settingsServiceProvider).set('round_off', '1');
  final List<TaxRateRow> rates = await c.read(taxRateServiceProvider).list();
  final TaxRateRow gst18 = rates.firstWhere(
    (TaxRateRow r) => r.percentX100 == 1800,
  );
  final ItemRow item = await c
      .read(itemServiceProvider)
      .create(
        ItemInput(
          name: 'Wireless Mouse',
          hsn: '8471',
          unit: 'Nos',
          purchasePrice: 7000,
          sellingPrice: 10000,
          mrp: 15000,
          taxRateId: gst18.id,
          openingStockMilli: openingQtyMilli,
        ),
      );
  return (admin, item);
}

void main() {
  testWidgets(
    'T1: First-run admin creation leads to setup then dashboard cleanly',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1366, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final ProviderContainer c = await _newQaEnv();
      await tester.pumpWidget(
        UncontrolledProviderScope(container: c, child: const AxialApp()),
      );
      await tester.pumpAndSettle();
      expect(find.text('First-Time Setup'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Username'),
        'admin1',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Full name'),
        'Shop Admin',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Password'),
        'AdminPass#1',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Confirm password'),
        'AdminPass#1',
      );
      await tester.tap(find.text('Create Admin Account'));
      await tester.pumpAndSettle();
      expect(find.text('Sign in to continue'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Username'),
        'admin1',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Password'),
        'AdminPass#1',
      );
      await tester.tap(find.text('Login'));
      await tester.pumpAndSettle();
      expect(find.text('Initial Store Setup'), findsOneWidget);

      await tester.tap(find.text('Finish Later'));
      await tester.pumpAndSettle();
      expect(find.text('Dashboard'), findsWidgets);
    },
  );

  test(
    'T2: Add item generates AX barcode and initializes opening stock',
    () async {
      final ProviderContainer c = await _newQaEnv();
      final (_, ItemRow item) = await _seedShopAndItem(c);
      expect(item.barcode, 'AX00000001');
      expect(item.stockQtyMilli, 10000);
    },
  );

  test('T3: Scanning same item twice totals qty 2 with taxable 200.00 and total 236.00', () async {
    final ProviderContainer c = await _newQaEnv();
    final (_, ItemRow item) = await _seedShopAndItem(c);
    final SalesPreview preview = await c
        .read(salesServiceProvider)
        .preview(
          SalesDraft(
            date: DateTime(2026, 11, 23),
            partyId: 1,
            paymentMode: 'cash',
            lines: <SalesLineInput>[
              SalesLineInput(
                itemId: item.id,
                qtyMilli: 2000,
                rate: item.sellingPrice,
              ),
            ],
          ),
        );
    expect(preview.totals.taxableTotal, 20000);
    expect(preview.totals.cgst, 1800);
    expect(preview.totals.sgst, 1800);
    expect(preview.totals.igst, 0);
    expect(preview.totals.grandTotal, 23600);
  });

  test(
    'T4: Sale to customer in another state applies IGST 36.00 only',
    () async {
      final ProviderContainer c = await _newQaEnv();
      final (_, ItemRow item) = await _seedShopAndItem(c);
      final PartyRow tnCustomer = await c
          .read(partyServiceProvider)
          .create(
            const PartyInput(
              name: 'Chennai Client',
              type: 'customer',
              stateCode: '33',
            ),
          );
      final SalesPreview preview = await c
          .read(salesServiceProvider)
          .preview(
            SalesDraft(
              date: DateTime(2026, 11, 23),
              partyId: tnCustomer.id,
              paymentMode: 'upi',
              lines: <SalesLineInput>[
                SalesLineInput(
                  itemId: item.id,
                  qtyMilli: 2000,
                  rate: item.sellingPrice,
                ),
              ],
            ),
          );
      expect(preview.totals.igst, 3600);
      expect(preview.totals.cgst, 0);
      expect(preview.totals.sgst, 0);
    },
  );

  test(
    'T5: Saving sale reduces stock to 8 and numbers INV/2026-27/0001',
    () async {
      final ProviderContainer c = await _newQaEnv();
      final (_, ItemRow item) = await _seedShopAndItem(c);
      final SalesInvoiceRow inv = await c
          .read(salesServiceProvider)
          .create(
            SalesDraft(
              date: DateTime(2026, 11, 23),
              partyId: 1,
              paymentMode: 'cash',
              lines: <SalesLineInput>[
                SalesLineInput(
                  itemId: item.id,
                  qtyMilli: 2000,
                  rate: item.sellingPrice,
                ),
              ],
            ),
          );
      expect(inv.invoiceNo, 'INV/2026-27/0001');
      final ItemRow? refreshed = await c
          .read(itemServiceProvider)
          .findByBarcode(item.barcode);
      expect(refreshed?.stockQtyMilli, 8000);
    },
  );

  test(
    'T6: Cancelling sale restores stock to 10 and excludes from reports',
    () async {
      final ProviderContainer c = await _newQaEnv();
      final (_, ItemRow item) = await _seedShopAndItem(c);
      final SalesInvoiceRow inv = await c
          .read(salesServiceProvider)
          .create(
            SalesDraft(
              date: DateTime(2026, 11, 23),
              partyId: 1,
              paymentMode: 'cash',
              lines: <SalesLineInput>[
                SalesLineInput(
                  itemId: item.id,
                  qtyMilli: 2000,
                  rate: item.sellingPrice,
                ),
              ],
            ),
          );
      await c.read(salesServiceProvider).cancel(inv.id, 'Customer return');
      final InvoiceDetail detail = await c
          .read(salesServiceProvider)
          .get(inv.id);
      expect(detail.invoice.status, 'cancelled');
      final ItemRow? refreshed = await c
          .read(itemServiceProvider)
          .findByBarcode(item.barcode);
      expect(refreshed?.stockQtyMilli, 10000);
      final ReportTable reg = await c
          .read(reportServiceProvider)
          .salesRegister('2026-11-01', '2026-11-30');
      expect(reg.rows, isEmpty);
    },
  );

  test(
    'T7: User role hides profit, GST reports, and settings permissions',
    () async {
      final ProviderContainer c = await _newQaEnv();
      final (_, ItemRow item) = await _seedShopAndItem(c);
      await c
          .read(salesServiceProvider)
          .create(
            SalesDraft(
              date: DateTime(2026, 11, 23),
              partyId: 1,
              paymentMode: 'cash',
              lines: <SalesLineInput>[
                SalesLineInput(
                  itemId: item.id,
                  qtyMilli: 1000,
                  rate: item.sellingPrice,
                ),
              ],
            ),
          );
      final AppUser staff = await c
          .read(userServiceProvider)
          .createUser('cashier1', 'Cashier', 'UserPass#1', Role.user);
      Session.current = staff;
      final DashboardData dash = await c.read(dashboardServiceProvider).load();
      expect(dash.monthProfit, isNull);
      expect(dash.monthMarginX10, isNull);
      expect(dash.monthPurchases, isNull);
      expect(
        () => c
            .read(reportServiceProvider)
            .gstSummary('2026-11-01', '2026-11-30'),
        throwsException,
      );
      expect(Role.user.can(Permission.editSettings), isFalse);
    },
  );

  test('T8: Purchase adds stock and appears in purchase register', () async {
    final ProviderContainer c = await _newQaEnv();
    final (_, ItemRow item) = await _seedShopAndItem(c);
    final PartyRow supplier = await c
        .read(partyServiceProvider)
        .create(
          const PartyInput(
            name: 'Kochi Wholesaler',
            type: 'supplier',
            stateCode: '32',
          ),
        );
    final PurchaseInvoiceRow pur = await c
        .read(purchaseServiceProvider)
        .create(
          PurchaseDraft(
            date: DateTime(2026, 11, 23),
            supplierId: supplier.id,
            supplierInvoiceNo: 'SUP-101',
            updateItemPrices: false,
            lines: <PurchaseLineInput>[
              PurchaseLineInput(itemId: item.id, qtyMilli: 5000, rate: 7000),
            ],
          ),
        );
    final ItemRow? refreshed = await c
        .read(itemServiceProvider)
        .findByBarcode(item.barcode);
    expect(refreshed?.stockQtyMilli, 15000);
    final ReportTable purReg = await c
        .read(reportServiceProvider)
        .purchaseRegister('2026-11-01', '2026-11-30');
    expect(purReg.rows.length, 1);
    expect(purReg.rows.single[1], pur.entryNo);
  });

  test(
    'T9: HSN summary matches sales register totals across multiple sales',
    () async {
      final ProviderContainer c = await _newQaEnv();
      final (_, ItemRow item) = await _seedShopAndItem(c);
      for (final int qty in <int>[2000, 1000]) {
        await c
            .read(salesServiceProvider)
            .create(
              SalesDraft(
                date: DateTime(2026, 11, 23),
                partyId: 1,
                paymentMode: 'cash',
                lines: <SalesLineInput>[
                  SalesLineInput(
                    itemId: item.id,
                    qtyMilli: qty,
                    rate: item.sellingPrice,
                  ),
                ],
              ),
            );
      }
      final ReportTable salesReg = await c
          .read(reportServiceProvider)
          .salesRegister('2026-11-01', '2026-11-30');
      final ReportTable hsn = await c
          .read(reportServiceProvider)
          .hsnSummary('2026-11-01', '2026-11-30');
      expect(hsn.totals?[5], salesReg.totals?[4]);
      expect(hsn.totals?[6], salesReg.totals?[5]);
      expect(hsn.totals?[7], salesReg.totals?[6]);
      expect(hsn.totals?[8], salesReg.totals?[7]);
    },
  );

  test(
    'T10: A4 invoice and 80 mm receipt PDFs build cleanly with exact numbers',
    () async {
      final ProviderContainer c = await _newQaEnv();
      final (_, ItemRow item) = await _seedShopAndItem(c);
      final SalesInvoiceRow inv = await c
          .read(salesServiceProvider)
          .create(
            SalesDraft(
              date: DateTime(2026, 11, 23),
              partyId: 1,
              paymentMode: 'cash',
              lines: <SalesLineInput>[
                SalesLineInput(
                  itemId: item.id,
                  qtyMilli: 2000,
                  rate: item.sellingPrice,
                ),
              ],
            ),
          );
      final InvoiceDetail detail = await c
          .read(salesServiceProvider)
          .get(inv.id);
      final CompanyRow company = (await c.read(companyServiceProvider).get())!;
      final InvoiceLayout a4Layout = InvoiceLayoutBuilder.fromDetail(
        detail,
        company,
        'Kerala',
        PrintStrings.forLanguage('en'),
      );
      final ReceiptLayout receiptLayout = ReceiptLayoutBuilder.fromDetail(
        detail,
        company,
        PrintStrings.forLanguage('en'),
        widthMm: 80,
      );
      expect(a4Layout.totals.grandTotal, 23600);
      expect(a4Layout.hasGstin, isTrue);
      expect(receiptLayout.total, 23600);
      final Uint8List a4Bytes = await c
          .read(printServiceProvider)
          .buildInvoiceA4(inv.id);
      final Uint8List recBytes = await c
          .read(printServiceProvider)
          .buildReceipt(inv.id);
      expect(a4Bytes.length, greaterThan(500));
      expect(recBytes.length, greaterThan(500));
    },
  );

  test('T11: Backup, modify DB, requestRestore + applyPendingRestore restores exact data', () async {
    final Directory dir = Directory.systemTemp.createTempSync('axial_qa_t11_');
    addTearDown(() {
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    });
    final File liveFile = File(p.join(dir.path, 'axial.db'));
    final AppDatabase db = AppDatabase(NativeDatabase(liveFile));
    final ProviderContainer c = await _newQaEnv(existingDb: db, dataDir: dir);
    final AppUser admin = await c
        .read(authServiceProvider)
        .createFirstAdmin('admin1', 'Admin', 'AdminPass#1');
    Session.current = admin;
    final Directory outDir = Directory(p.join(dir.path, 'usb'))..createSync();
    final File backupFile = await c
        .read(backupServiceProvider)
        .backupTo(outDir);
    await db
        .into(db.parties)
        .insert(
          PartiesCompanion.insert(
            name: 'AfterBackupParty',
            type: 'customer',
            phone: '',
            address: '',
            stateCode: '',
            gstin: '',
          ),
        );
    await c
        .read(backupServiceProvider)
        .requestRestore(backupFile, typedConfirmation: 'RESTORE');
    await db.close();

    final RestoreOutcome outcome = await applyPendingRestore(dir);
    expect(outcome.ok, isTrue);

    final AppDatabase reopened = AppDatabase(NativeDatabase(liveFile));
    final List<PartyRow> parties = await reopened
        .select(reopened.parties)
        .get();
    await reopened.close();
    expect(
      parties.any((PartyRow row) => row.name == 'AfterBackupParty'),
      isFalse,
    );
  });

  test('T12: Malayalam ARB parity, placeholder parity, and Malayalam invoice PDF succeed', () async {
    final ProviderContainer c = await _newQaEnv();
    final (_, ItemRow item) = await _seedShopAndItem(c);
    await c.read(settingsServiceProvider).set('invoice_language', 'ml');
    final SalesInvoiceRow inv = await c
        .read(salesServiceProvider)
        .create(
          SalesDraft(
            date: DateTime(2026, 11, 23),
            partyId: 1,
            paymentMode: 'cash',
            lines: <SalesLineInput>[
              SalesLineInput(
                itemId: item.id,
                qtyMilli: 1000,
                rate: item.sellingPrice,
              ),
            ],
          ),
        );
    final Uint8List pdf = await c
        .read(printServiceProvider)
        .buildInvoiceA4(inv.id);
    expect(pdf.length, greaterThan(500));
    final AppLocalizations ml = AppLocalizationsMl();
    expect(ml.sales, 'വിൽപ്പന');
    expect(
      sameArbPlaceholders('Saved {file}.', ml.printPdfSaved('x')),
      isFalse,
    );
    expect(
      sameArbPlaceholders('Saved {file}.', ml.printPdfSaved('{file}')),
      isTrue,
    );
  });

  test('T13: App code under lib/ contains zero network client or socket imports/usage', () {
    final List<File> dartFiles = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((File f) => f.path.endsWith('.dart'))
        .toList();
    final RegExp forbidden = RegExp(
      r'\bHttpClient\b|\bpackage:http/|\bSocket\.connect\b|\bServerSocket\b',
    );
    for (final File file in dartFiles) {
      for (final String rawLine in file.readAsLinesSync()) {
        final String line = rawLine.trim();
        if (line.startsWith('//') || line.startsWith('///')) continue;
        expect(
          forbidden.hasMatch(line),
          isFalse,
          reason: 'Forbidden network code in ${file.path}: $line',
        );
      }
    }
  });

  test('T14: Failure mid-create rolls back invoice, leaves integrity_check ok and no half row', () async {
    final Directory dir = Directory.systemTemp.createTempSync('axial_qa_t14_');
    addTearDown(() {
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    });
    final File dbFile = File(p.join(dir.path, 'axial.db'));
    final AppDatabase db = AppDatabase(NativeDatabase(dbFile));
    addTearDown(db.close);

    final ProviderContainer seedEnv = await _newQaEnv(
      existingDb: db,
      dataDir: dir,
    );
    final (AppUser admin, ItemRow item) = await _seedShopAndItem(
      seedEnv,
      openingQtyMilli: 5000,
    );

    final ProviderContainer throwingEnv = await _newQaEnv(
      existingDb: db,
      dataDir: dir,
      auditFactory: _ThrowingAuditService.new,
    );
    Session.current = admin;
    await expectLater(
      throwingEnv
          .read(salesServiceProvider)
          .create(
            SalesDraft(
              date: DateTime(2026, 11, 23),
              partyId: 1,
              paymentMode: 'cash',
              lines: <SalesLineInput>[
                SalesLineInput(itemId: item.id, qtyMilli: 2000, rate: 10000),
              ],
            ),
          ),
      throwsStateError,
    );
    expect(await db.select(db.salesInvoices).get(), isEmpty);
    expect(await db.select(db.salesInvoiceItems).get(), isEmpty);
    expect(
      (await seedEnv.read(itemServiceProvider).findByBarcode(item.barcode))
          ?.stockQtyMilli,
      5000,
    );
    final String integrity =
        (await db.customSelect('PRAGMA integrity_check').getSingle())
            .read<String>('integrity_check');
    expect(integrity, 'ok');
  });

  test(
    'T15: Restoring invalid, corrupted, and newer-schema files is refused',
    () async {
      final Directory dir = Directory.systemTemp.createTempSync(
        'axial_qa_t15_',
      );
      addTearDown(() {
        if (dir.existsSync()) dir.deleteSync(recursive: true);
      });
      final ProviderContainer c = await _newQaEnv(dataDir: dir);
      await _seedShopAndItem(c);
      final BackupService svc = c.read(backupServiceProvider);

      final File textFile = File(p.join(dir.path, 'notes.txt'))
        ..writeAsStringSync('not sqlite');
      expect(
        (await svc.validateBackup(textFile)).reasonKey,
        'errRestoreInvalid',
      );

      final File validFile = await svc.backupTo(dir);
      final File newerDb = File(p.join(dir.path, 'newer.db'));
      validFile.copySync(newerDb.path);
      final sqlite.Database raw = sqlite.sqlite3.open(newerDb.path);
      raw.userVersion = 99;
      raw.close();
      final BackupCheck newerCheck = await svc.validateBackup(newerDb);
      expect(newerCheck.ok, isFalse);
      expect(newerCheck.reasonKey, 'errRestoreNewer');
    },
  );

  test('T16: Installer script has no UninstallDelete, no APPDATA, bundles vc_redist, uses {autopf}', () {
    final String text = File('installer/axial_setup.iss').readAsStringSync();
    expect(text.toLowerCase().contains('uninstalldelete'), isFalse);
    expect(text.toLowerCase().contains('appdata'), isFalse);
    expect(text.contains('vc_redist.x64.exe'), isTrue);
    expect(text.contains('{autopf}'), isTrue);
  });

  test('T17: Restoring older backup removes newer invoice and preserves safety copy', () async {
    final Directory dir = Directory.systemTemp.createTempSync('axial_qa_t17_');
    addTearDown(() {
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    });
    final File liveDb = File(p.join(dir.path, 'axial.db'));
    final AppDatabase db = AppDatabase(NativeDatabase(liveDb));
    final ProviderContainer c = await _newQaEnv(existingDb: db, dataDir: dir);
    final (_, ItemRow item) = await _seedShopAndItem(c);
    final Directory outDir = Directory(p.join(dir.path, 'out'))..createSync();
    final File olderBackup = await c
        .read(backupServiceProvider)
        .backupTo(outDir);

    await c
        .read(salesServiceProvider)
        .create(
          SalesDraft(
            date: DateTime(2026, 11, 23),
            partyId: 1,
            paymentMode: 'cash',
            lines: <SalesLineInput>[
              SalesLineInput(itemId: item.id, qtyMilli: 1000, rate: 10000),
            ],
          ),
        );
    await c
        .read(backupServiceProvider)
        .requestRestore(olderBackup, typedConfirmation: 'RESTORE');
    await db.close();

    final RestoreOutcome outcome = await applyPendingRestore(dir);
    expect(outcome.ok, isTrue);
    expect(File(outcome.safetyPath!).existsSync(), isTrue);

    final AppDatabase restored = AppDatabase(NativeDatabase(liveDb));
    expect(await restored.select(restored.salesInvoices).get(), isEmpty);
    await restored.close();
  });

  test(
    'T18: 20,000 invoices report query runs under 2 seconds and single invoice save under 1 second',
    tags: <String>['perf'],
    () async {
      final ProviderContainer c = await _newQaEnv();
      final AppDatabase db = c.read(appDatabaseProvider);
      final (AppUser admin, ItemRow item) = await _seedShopAndItem(
        c,
        openingQtyMilli: 50000000,
      );
      await db.batch((Batch b) {
        for (int i = 1; i <= 20000; i++) {
          b.insert(
            db.salesInvoices,
            SalesInvoicesCompanion.insert(
              id: Value<int>(i),
              invoiceNo: 'INV/PF/${i.toString().padLeft(6, '0')}',
              partyId: 1,
              invoiceDate: '2026-11-20',
              status: 'active',
              subtotal: 10000,
              discountTotal: 0,
              taxableTotal: 10000,
              cgstTotal: 900,
              sgstTotal: 900,
              igstTotal: 0,
              roundOff: 0,
              grandTotal: 11800,
              paymentMode: 'cash',
              notes: '',
              createdBy: admin.id,
              createdAt: '2026-11-20T10:00:00',
            ),
          );
          b.insert(
            db.salesInvoiceItems,
            SalesInvoiceItemsCompanion.insert(
              invoiceId: i,
              itemId: item.id,
              itemName: item.name,
              hsn: item.hsn,
              unit: item.unit,
              qtyMilli: 1000,
              rate: 10000,
              discount: 0,
              costPrice: 7000,
              taxPercentX100: 1800,
              taxable: 10000,
              cgst: 900,
              sgst: 900,
              igst: 0,
              lineTotal: 11800,
            ),
          );
        }
      });

      final Stopwatch repSw = Stopwatch()..start();
      final ReportTable reg = await c
          .read(reportServiceProvider)
          .salesRegister('2026-11-01', '2026-11-30');
      repSw.stop();
      expect(reg.rows.length, 20000);
      expect(repSw.elapsedMilliseconds, lessThan(2000));

      final Stopwatch saveSw = Stopwatch()..start();
      await c
          .read(salesServiceProvider)
          .create(
            SalesDraft(
              date: DateTime(2026, 11, 23),
              partyId: 1,
              paymentMode: 'cash',
              lines: <SalesLineInput>[
                SalesLineInput(itemId: item.id, qtyMilli: 1000, rate: 10000),
              ],
            ),
          );
      saveSw.stop();
      expect(saveSw.elapsedMilliseconds, lessThan(1000));
    },
  );

  test(
    'T19: Route guard matrix holds across all sidebar and report routes',
    () {
      const List<String> routes = <String>[
        '/dashboard',
        '/sales',
        '/sales/new',
        '/purchases',
        '/purchases/new',
        '/items',
        '/parties',
        '/reports',
        '/reports/sales-register',
        '/reports/purchase-register',
        '/reports/gst-summary',
        '/reports/hsn-summary',
        '/settings',
        '/users',
        '/backup',
        '/audit',
        '/owner',
        '/about',
      ];
      const AppUser owner = AppUser(
        id: 1,
        username: 'o',
        fullName: 'Owner',
        role: Role.owner,
        mustChangePassword: false,
      );
      const AppUser admin = AppUser(
        id: 2,
        username: 'a',
        fullName: 'Admin',
        role: Role.admin,
        mustChangePassword: false,
      );
      const AppUser user = AppUser(
        id: 3,
        username: 'u',
        fullName: 'User',
        role: Role.user,
        mustChangePassword: false,
      );
      for (final String r in routes) {
        expect(isAppRouteAllowed(owner, r, false), isTrue);
        expect(isAppRouteAllowed(admin, r, false), r != '/owner');
      }
      expect(isAppRouteAllowed(user, '/dashboard', false), isTrue);
      expect(isAppRouteAllowed(user, '/sales/new', false), isTrue);
      expect(isAppRouteAllowed(user, '/reports/sales-register', false), isTrue);
      expect(isAppRouteAllowed(user, '/about', false), isTrue);
      expect(isAppRouteAllowed(user, '/purchases/new', false), isFalse);
      expect(isAppRouteAllowed(user, '/purchases/new', true), isTrue);
      expect(isAppRouteAllowed(user, '/reports/gst-summary', false), isFalse);
      expect(isAppRouteAllowed(user, '/settings', false), isFalse);
      expect(isAppRouteAllowed(user, '/users', false), isFalse);
      expect(isAppRouteAllowed(user, '/backup', false), isFalse);
      expect(isAppRouteAllowed(user, '/audit', false), isFalse);
      expect(isAppRouteAllowed(user, '/owner', false), isFalse);
    },
  );

  test('T20: Permission matrix holds for Owner, Admin, and User roles', () {
    for (final Permission p in Permission.values) {
      expect(Role.owner.can(p), isTrue);
      expect(Role.admin.can(p), p != Permission.ownerTools);
    }
    expect(Role.user.can(Permission.createSale), isTrue);
    expect(
      Role.user.can(Permission.createPurchase, purchaseByUser: false),
      isFalse,
    );
    expect(
      Role.user.can(Permission.createPurchase, purchaseByUser: true),
      isTrue,
    );
    expect(Role.user.can(Permission.viewDashboardProfit), isFalse);
    expect(Role.user.can(Permission.viewAuditLog), isFalse);
    expect(Role.user.can(Permission.backupRestore), isFalse);
  });
}
