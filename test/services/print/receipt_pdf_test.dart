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
import 'package:axial_billing/services/print/receipt_layout.dart';
import 'package:axial_billing/services/print/receipt_pdf.dart';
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

  const CompanyRow company = CompanyRow(
    id: 1,
    name: 'Test Shop',
    address: 'MG Road, Kochi',
    phone: '9876543210',
    email: '',
    gstin: '32AAAAA0000A1Z5',
    stateCode: '32',
    stateName: 'Kerala',
    logoPath: null,
    invoiceFooter: 'Visit again!',
    appName: 'AXIAL',
    appLogoPath: null,
  );

  test('buildReceiptPdf renders 80 mm and 58 mm PDFs with Code 128 barcode, Malayalam names, and cancelled mark', () async {
    final pw.ThemeData theme = await loadFontTheme();
    const InvoiceDetail detail = InvoiceDetail(
      invoice: SalesInvoiceRow(
        id: 1,
        invoiceNo: 'INV/2026-27/0001',
        partyId: 1,
        invoiceDate: '2026-11-23',
        status: 'active',
        subtotal: 20000,
        discountTotal: 0,
        taxableTotal: 20000,
        cgstTotal: 1800,
        sgstTotal: 1800,
        igstTotal: 0,
        roundOff: 0,
        grandTotal: 23600,
        paymentMode: 'cash',
        notes: '',
        createdBy: 1,
        createdAt: '2026-11-23T10:00:00',
      ),
      lines: <SalesInvoiceItemRow>[
        SalesInvoiceItemRow(
          id: 1,
          invoiceId: 1,
          itemId: 1,
          itemName: 'അരി T-A',
          hsn: '1234',
          unit: 'Nos',
          qtyMilli: 2000,
          rate: 10000,
          discount: 0,
          costPrice: 5000,
          taxPercentX100: 1800,
          taxable: 20000,
          cgst: 1800,
          sgst: 1800,
          igst: 0,
          lineTotal: 23600,
        ),
      ],
      party: PartyRow(
        id: 1,
        type: 'customer',
        name: 'Walk-in Customer',
        phone: '',
        address: '',
        stateCode: '',
        gstin: '',
        isWalkin: 1,
        isActive: 1,
      ),
    );

    final ReceiptLayout r80 = ReceiptLayoutBuilder.fromDetail(
      detail,
      company,
      PrintStrings.forLanguage('en'),
      widthMm: 80,
    );
    final Uint8List bytes80 = await buildReceiptPdf(r80, theme);
    expect(ascii.decode(bytes80.sublist(0, 5)), '%PDF-');

    final ReceiptLayout r58 = ReceiptLayoutBuilder.fromDetail(
      detail,
      company,
      PrintStrings.forLanguage('en'),
      widthMm: 58,
    );
    final Uint8List bytes58 = await buildReceiptPdf(r58, theme);
    expect(ascii.decode(bytes58.sublist(0, 5)), '%PDF-');
    expect(bytes58, isNot(equals(bytes80)));

    final ReceiptLayout cancelled = ReceiptLayoutBuilder.fromDetail(
      InvoiceDetail(
        invoice: detail.invoice.copyWith(status: 'cancelled'),
        lines: detail.lines,
        party: detail.party,
      ),
      company,
      PrintStrings.forLanguage('en'),
      widthMm: 80,
    );
    final Uint8List bytesCancelled = await buildReceiptPdf(cancelled, theme);
    expect(bytesCancelled, isNot(equals(bytes80)));
  });

  test('PrintService.printInvoice(PrintKind.receipt) uses receipt_width_mm and default_receipt_printer', () async {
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
        .set('default_receipt_printer', 'EPSON TM-T82');
    await container.read(settingsServiceProvider).set('receipt_width_mm', '58');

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
    final PartyRow walkIn = await container.read(partyServiceProvider).walkIn();
    final SalesInvoiceRow inv = await container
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

    final PrintService service = PrintService(
      gateway,
      container.read(salesServiceProvider),
      container.read(companyServiceProvider),
      container.read(settingsServiceProvider),
      container.read(itemServiceProvider),
      themeLoader: loadFontTheme,
    );

    Session.current = staffUser;
    await service.printInvoice(inv.id, PrintKind.receipt);
    expect(gateway.calls.single.kind, 'direct');
    expect(gateway.calls.single.printerName, 'EPSON TM-T82');
    expect(gateway.calls.single.format!.width, PdfPageFormat.roll57.width);
    expect(ascii.decode(gateway.calls.single.bytes.sublist(0, 5)), '%PDF-');
  });
}
