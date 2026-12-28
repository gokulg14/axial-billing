import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:axial_billing/core/pdf/pdf_fonts.dart';
import 'package:axial_billing/core/pdf/print_strings.dart';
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
import 'package:axial_billing/services/print/invoice_layout.dart';
import 'package:axial_billing/services/print/invoice_pdf.dart';
import 'package:axial_billing/services/print_service.dart';
import 'package:axial_billing/services/sales_service.dart';
import 'package:axial_billing/services/settings_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../helpers/fake_printer_gateway.dart';

void main() {
  const AppUser adminUser = AppUser(
    id: 1,
    username: 'admin1',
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

  Future<pw.ThemeData> loadFontTheme() => PdfFonts.theme(
    loader: (String assetPath) async {
      final Uint8List bytes = await File(assetPath).readAsBytes();
      return ByteData.sublistView(bytes);
    },
  );

  InvoiceDetail makeDetail({
    required int lineCount,
    bool cancelled = false,
    bool interState = false,
    String itemNamePrefix = 'Item',
  }) {
    final List<SalesInvoiceItemRow> lines = <SalesInvoiceItemRow>[
      for (int i = 1; i <= lineCount; i++)
        SalesInvoiceItemRow(
          id: i,
          invoiceId: 1,
          itemId: i,
          itemName: '$itemNamePrefix $i',
          hsn: '1234',
          unit: 'Nos',
          qtyMilli: 1000,
          rate: 10000,
          discount: 0,
          costPrice: 5000,
          taxPercentX100: 1800,
          taxable: 10000,
          cgst: interState ? 0 : 900,
          sgst: interState ? 0 : 900,
          igst: interState ? 1800 : 0,
          lineTotal: 11800,
        ),
    ];
    return InvoiceDetail(
      invoice: SalesInvoiceRow(
        id: 1,
        invoiceNo: 'INV/2026-27/0001',
        partyId: interState ? 2 : 1,
        invoiceDate: '2026-11-23',
        status: cancelled ? 'cancelled' : 'active',
        subtotal: 10000 * lineCount,
        discountTotal: 0,
        taxableTotal: 10000 * lineCount,
        cgstTotal: interState ? 0 : 900 * lineCount,
        sgstTotal: interState ? 0 : 900 * lineCount,
        igstTotal: interState ? 1800 * lineCount : 0,
        roundOff: 0,
        grandTotal: 11800 * lineCount,
        paymentMode: 'cash',
        notes: '',
        createdBy: 1,
        createdAt: '2026-11-23T10:00:00',
      ),
      lines: lines,
      party: PartyRow(
        id: interState ? 2 : 1,
        type: 'customer',
        name: interState ? 'Meera Traders' : 'Ravi',
        phone: '9876543210',
        address: interState ? 'Chennai' : 'Kochi',
        stateCode: interState ? '33' : '32',
        gstin: interState ? '33AAAAA0000A1Z5' : '',
        isWalkin: 0,
        isActive: 1,
      ),
    );
  }

  const CompanyRow company = CompanyRow(
    id: 1,
    name: 'Test Shop',
    address: 'MG Road, Kochi',
    phone: '9876543210',
    email: 'shop@test.com',
    gstin: '32AAAAA0000A1Z5',
    stateCode: '32',
    stateName: 'Kerala',
    logoPath: null,
    invoiceFooter: 'Thank you for your business!',
    appName: 'AXIAL',
    appLogoPath: null,
  );

  int countPdfPages(Uint8List bytes) =>
      RegExp(r'/Type\s*/Page\b').allMatches(latin1.decode(bytes)).length;

  test('buildInvoiceA4Pdf builds 1-page (3 lines), multi-page with repeat header (80 lines), Malayalam, and cancelled watermark', () async {
    final pw.ThemeData theme = await loadFontTheme();
    final PrintStrings strings = PrintStrings.forLanguage('en');

    // 3 lines -> 1 page.
    final InvoiceLayout layout3 = InvoiceLayoutBuilder.fromDetail(
      makeDetail(lineCount: 3),
      company,
      'Kerala',
      strings,
    );
    final Uint8List pdf3 = await buildInvoiceA4Pdf(layout3, theme);
    expect(ascii.decode(pdf3.sublist(0, 5)), '%PDF-');
    expect(countPdfPages(pdf3), 1);

    // 80 lines -> > 1 page, and table header row sets repeat: true.
    final InvoiceLayout layout80 = InvoiceLayoutBuilder.fromDetail(
      makeDetail(lineCount: 80),
      company,
      'Kerala',
      strings,
    );
    expect(buildInvoiceItemsHeaderRow(layout80).repeat, isTrue);
    final Uint8List pdf80 = await buildInvoiceA4Pdf(layout80, theme);
    expect(countPdfPages(pdf80), greaterThan(1));

    // Cancelled invoice differs from active invoice (diagonal CANCELLED watermark).
    final InvoiceLayout cancelledLayout = InvoiceLayoutBuilder.fromDetail(
      makeDetail(lineCount: 3, cancelled: true),
      company,
      'Kerala',
      strings,
    );
    final Uint8List pdfCancelled = await buildInvoiceA4Pdf(
      cancelledLayout,
      theme,
    );
    expect(ascii.decode(pdfCancelled.sublist(0, 5)), '%PDF-');
    expect(pdfCancelled, isNot(equals(pdf3)));

    // Malayalam item names render cleanly without missing glyphs crash.
    final InvoiceLayout mlLayout = InvoiceLayoutBuilder.fromDetail(
      makeDetail(lineCount: 2, itemNamePrefix: 'അരി പഞ്ചസാര'),
      company,
      'Kerala',
      PrintStrings.forLanguage('ml'),
    );
    final Uint8List pdfMl = await buildInvoiceA4Pdf(mlLayout, theme);
    expect(ascii.decode(pdfMl.sublist(0, 5)), '%PDF-');
  });

  test('PrintService.buildInvoiceA4 & printInvoice(PrintKind.a4) route to invoice printer and allow User role', () async {
    final DateTime fixedClock = DateTime(2026, 11, 23, 10, 0);
    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    final FakePrinterGateway gateway = FakePrinterGateway();
    final ProviderContainer container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => fixedClock),
        printerGatewayProvider.overrideWithValue(gateway),
        passwordHasherProvider.overrideWithValue(
          const PasswordHasher(iterations: 10, useIsolate: false),
        ),
      ],
    );
    addTearDown(() async {
      Session.current = null;
      container.dispose();
      await db.close();
    });

    await container
        .read(authServiceProvider)
        .createFirstAdmin('admin1', 'Shop Admin', 'pass1234');
    Session.current = adminUser;
    await container.read(companyServiceProvider).save(company);
    await container
        .read(settingsServiceProvider)
        .set('default_invoice_printer', 'HP LaserJet');
    final ItemRow item = await container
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
    final PartyRow customer = await container
        .read(partyServiceProvider)
        .create(
          const PartyInput(type: 'customer', name: 'Ravi', stateCode: '32'),
        );
    final SalesInvoiceRow inv = await container
        .read(salesServiceProvider)
        .create(
          SalesDraft(
            date: fixedClock,
            partyId: customer.id,
            lines: <SalesLineInput>[
              SalesLineInput(itemId: item.id, qtyMilli: 2000, rate: 10000),
            ],
          ),
        );

    final PrintService service = PrintService(
      gateway,
      container.read(salesServiceProvider),
      container.read(companyServiceProvider),
      container.read(settingsServiceProvider),
      container.read(itemServiceProvider),
      themeLoader: loadFontTheme,
      // Even with non-null bogus logoPath, loader returns null and PDF still succeeds.
      fileBytesLoader: (_) async => null,
    );

    // User role can build and print A4 invoice.
    Session.current = staffUser;
    await service.printInvoice(inv.id, PrintKind.a4);
    expect(gateway.calls, hasLength(1));
    expect(gateway.calls.single.kind, 'direct');
    expect(gateway.calls.single.printerName, 'HP LaserJet');
    expect(gateway.calls.single.format, PdfPageFormat.a4);
    expect(ascii.decode(gateway.calls.single.bytes.sublist(0, 5)), '%PDF-');
  });
}
