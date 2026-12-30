import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:axial_billing/core/errors/app_exception.dart';
import 'package:axial_billing/core/pdf/pdf_fonts.dart';
import 'package:axial_billing/core/session/app_user.dart';
import 'package:axial_billing/core/session/role.dart';
import 'package:axial_billing/core/session/session.dart';
import 'package:axial_billing/data/database.dart';
import 'package:axial_billing/data/providers.dart';
import 'package:axial_billing/services/auth_service.dart';
import 'package:axial_billing/services/company_service.dart';
import 'package:axial_billing/services/item_service.dart';
import 'package:axial_billing/services/print/label_pdf.dart';
import 'package:axial_billing/services/print_service.dart';
import 'package:axial_billing/services/sales_service.dart';
import 'package:axial_billing/services/settings_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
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

  int countPdfPages(Uint8List bytes) =>
      RegExp(r'/Type\s*/Page\b').allMatches(latin1.decode(bytes)).length;

  test('labelSlots computes 3x8 startPosition 5 (30 labels -> 2 pages, slot 0 = row 1 col 1) and startPosition 1 (24 labels -> 1 page)', () {
    const LabelLayout layoutStart5 = LabelLayout(
      columns: 3,
      rows: 8,
      labelWidthMm: 70,
      labelHeightMm: 37,
      marginTopMm: 0,
      marginLeftMm: 0,
      gapXMm: 0,
      gapYMm: 0,
      startPosition: 5,
    );
    final List<LabelSlot> slots30 = labelSlots(layoutStart5, 30);
    expect(slots30, hasLength(30));
    expect(slots30.first, const LabelSlot(page: 0, row: 1, column: 1));
    expect(slots30[19], const LabelSlot(page: 0, row: 7, column: 2));
    expect(slots30[20], const LabelSlot(page: 1, row: 0, column: 0));
    expect(slots30.last, const LabelSlot(page: 1, row: 3, column: 0));

    const LabelLayout layoutStart1 = LabelLayout(
      columns: 3,
      rows: 8,
      labelWidthMm: 70,
      labelHeightMm: 37,
      marginTopMm: 0,
      marginLeftMm: 0,
      gapXMm: 0,
      gapYMm: 0,
      startPosition: 1,
    );
    final List<LabelSlot> slots24 = labelSlots(layoutStart1, 24);
    expect(slots24, hasLength(24));
    expect(slots24.every((LabelSlot s) => s.page == 0), isTrue);
  });

  test('buildLabelSheetPdf builds 2 pages for 30 labels from start 5, skips empty barcodes, and rejects invalid layouts & limits', () async {
    final pw.ThemeData theme = await loadFontTheme();
    const ItemRow withBarcode = ItemRow(
      id: 1,
      name: 'Item With Barcode',
      code: 'A1',
      barcode: 'AX00000001',
      hsn: '1234',
      unit: 'Nos',
      purchasePrice: 5000,
      sellingPrice: 10000,
      mrp: 12000,
      taxRateId: 3,
      stockQtyMilli: 10000,
      reorderLevelMilli: 0,
      isActive: 1,
      createdAt: '2026-11-23T10:00:00',
    );
    const ItemRow withoutBarcode = ItemRow(
      id: 2,
      name: 'No Barcode Sugar',
      code: 'NB1',
      barcode: '',
      hsn: '1234',
      unit: 'Nos',
      purchasePrice: 5000,
      sellingPrice: 10000,
      mrp: 12000,
      taxRateId: 3,
      stockQtyMilli: 10000,
      reorderLevelMilli: 0,
      isActive: 1,
      createdAt: '2026-11-23T10:00:00',
    );

    const LabelLayout layoutStart5 = LabelLayout(
      columns: 3,
      rows: 8,
      labelWidthMm: 70,
      labelHeightMm: 37,
      marginTopMm: 0,
      marginLeftMm: 0,
      gapXMm: 0,
      gapYMm: 0,
      startPosition: 5,
    );

    final LabelBuildResult result = await buildLabelSheetPdf(
      entries: <ResolvedLabelItem>[
        (item: withoutBarcode, copies: 2, useMrp: false),
        (item: withBarcode, copies: 30, useMrp: true),
      ],
      layout: layoutStart5,
      theme: theme,
    );
    expect(ascii.decode(result.bytes.sublist(0, 5)), '%PDF-');
    expect(countPdfPages(result.bytes), 2);
    expect(result.skippedItemNames, <String>['No Barcode Sugar']);

    // Grid overflowing A4 width/height fails with errLabelLayoutTooBig.
    const LabelLayout tooWide = LabelLayout(
      columns: 4,
      rows: 8,
      labelWidthMm: 70,
      labelHeightMm: 36,
      marginTopMm: 0,
      marginLeftMm: 0,
      gapXMm: 0,
      gapYMm: 0,
    );
    expect(
      () => labelSlots(tooWide, 1),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errLabelLayoutTooBig',
        ),
      ),
    );

    // Malayalam item names render cleanly on label sheet with bundled NotoSansMalayalam font.
    const ItemRow mlItem = ItemRow(
      id: 3,
      name: 'അരി പഞ്ചസാര',
      code: 'ML1',
      barcode: 'AX00000099',
      hsn: '1234',
      unit: 'Kg',
      purchasePrice: 5000,
      sellingPrice: 10000,
      mrp: 12000,
      taxRateId: 3,
      stockQtyMilli: 5000,
      reorderLevelMilli: 0,
      isActive: 1,
      createdAt: '2026-11-23T10:00:00',
    );
    final LabelBuildResult mlResult = await buildLabelSheetPdf(
      entries: <ResolvedLabelItem>[(item: mlItem, copies: 2, useMrp: false)],
      layout: layoutStart5,
      theme: theme,
    );
    expect(ascii.decode(mlResult.bytes.sublist(0, 5)), '%PDF-');
    expect(mlResult.skippedItemNames, isEmpty);

    // > 500 copies per item throws errInvalidLabelSetting; > 5000 total throws errTooManyLabels.
    await expectLater(
      buildLabelSheetPdf(
        entries: <ResolvedLabelItem>[
          (item: withBarcode, copies: 501, useMrp: false),
        ],
        layout: layoutStart5,
        theme: theme,
      ),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errInvalidLabelSetting',
        ),
      ),
    );

    await expectLater(
      buildLabelSheetPdf(
        entries: List<ResolvedLabelItem>.generate(
          11,
          (_) => (item: withBarcode, copies: 500, useMrp: false),
        ),
        layout: layoutStart5,
        theme: theme,
      ),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errTooManyLabels',
        ),
      ),
    );
  });

  test('ItemService.getByIds & PrintService.printLabels enforce permissions and send labels to label printer', () async {
    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    final FakePrinterGateway gateway = FakePrinterGateway();
    final ProviderContainer container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        printerGatewayProvider.overrideWithValue(gateway),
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
    await container
        .read(settingsServiceProvider)
        .set('default_label_printer', 'HP LaserJet');
    await container
        .read(settingsServiceProvider)
        .set('label_margin_top_mm', '0');

    final ItemService items = container.read(itemServiceProvider);
    final ItemRow i1 = await items.create(
      const ItemInput(
        name: 'Item One',
        hsn: '1234',
        unit: 'Nos',
        purchasePrice: 5000,
        sellingPrice: 10000,
        mrp: 11000,
        taxRateId: 3,
      ),
    );
    final ItemRow i2 = await items.create(
      const ItemInput(
        name: 'Item Two',
        hsn: '1234',
        unit: 'Nos',
        purchasePrice: 6000,
        sellingPrice: 12000,
        mrp: 13000,
        taxRateId: 3,
      ),
    );

    final PrintService service = PrintService(
      gateway,
      container.read(salesServiceProvider),
      container.read(companyServiceProvider),
      container.read(settingsServiceProvider),
      items,
      themeLoader: loadFontTheme,
    );

    // User can read items via getByIds, cannot print labels.
    Session.current = staffUser;
    expect(
      (await items.getByIds(<int>[i2.id, i1.id])).map((r) => r.id).toList(),
      <int>[i2.id, i1.id],
    );
    final LabelLayout layout = await LabelLayout.fromSettings(
      container.read(settingsServiceProvider),
      startPosition: 1,
    );
    await expectLater(
      service.printLabels(<LabelRequest>[
        LabelRequest(itemId: i1.id, copies: 2, useMrp: true),
      ], layout),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errNotAllowed',
        ),
      ),
    );

    // Admin prints labels to configured default_label_printer.
    Session.current = adminUser;
    final List<String> skipped = await service.printLabels(<LabelRequest>[
      LabelRequest(itemId: i1.id, copies: 2, useMrp: true),
      LabelRequest(itemId: i2.id, copies: 1, useMrp: false),
    ], layout);
    expect(skipped, isEmpty);
    expect(gateway.calls.single.kind, 'direct');
    expect(gateway.calls.single.printerName, 'HP LaserJet');
    expect(ascii.decode(gateway.calls.single.bytes.sublist(0, 5)), '%PDF-');
  });
}
