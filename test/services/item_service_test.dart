import 'dart:convert';
import 'dart:io';

import 'package:axial_billing/core/constants/item_validation.dart';
import 'package:axial_billing/core/errors/app_exception.dart';
import 'package:axial_billing/core/session/app_user.dart';
import 'package:axial_billing/core/session/role.dart';
import 'package:axial_billing/core/session/session.dart';
import 'package:axial_billing/data/database.dart';
import 'package:axial_billing/data/repositories/item_repository.dart';
import 'package:axial_billing/data/repositories/stock_repository.dart';
import 'package:axial_billing/data/repositories/tax_rate_repository.dart';
import 'package:axial_billing/services/audit_service.dart';
import 'package:axial_billing/services/item_service.dart';
import 'package:axial_billing/services/stock_service.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late ItemRepository itemRepo;
  late StockRepository stockRepo;
  late TaxRateRepository taxRepo;
  late AuditService audit;
  late StockService stockService;
  late ItemService itemService;

  const AppUser adminUser = AppUser(
    id: 1,
    username: 'admin',
    fullName: 'Admin',
    role: Role.admin,
    mustChangePassword: false,
  );
  const AppUser ownerUser = AppUser(
    id: 2,
    username: 'owner',
    fullName: 'Owner',
    role: Role.owner,
    mustChangePassword: false,
  );
  const AppUser staffUser = AppUser(
    id: 3,
    username: 'staff',
    fullName: 'Staff',
    role: Role.user,
    mustChangePassword: false,
  );

  // Seeded tax rates in AppDatabase: id 1 = 0%, id 2 = 5%, id 3 = 18%.
  const int tax0Id = 1;
  const int tax5Id = 2;
  const int tax18Id = 3;

  ItemInput makeInput({
    String name = 'T-A',
    String? code = 'TA',
    String? barcode,
    String hsn = '1234',
    String unit = 'Nos',
    int purchasePrice = 5000,
    int sellingPrice = 10000,
    int mrp = 10000,
    int taxRateId = tax18Id,
    int openingStockMilli = 10000,
    int reorderLevelMilli = 2000,
  }) {
    return ItemInput(
      name: name,
      code: code,
      barcode: barcode,
      hsn: hsn,
      unit: unit,
      purchasePrice: purchasePrice,
      sellingPrice: sellingPrice,
      mrp: mrp,
      taxRateId: taxRateId,
      openingStockMilli: openingStockMilli,
      reorderLevelMilli: reorderLevelMilli,
    );
  }

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    itemRepo = ItemRepository(db);
    stockRepo = StockRepository(db);
    taxRepo = TaxRateRepository(db);
    audit = AuditService(db, currentUserId: () => Session.current?.id);
    stockService = StockService(
      db,
      itemRepo,
      stockRepo,
      audit,
      clock: () => DateTime(2026, 12, 17, 10, 30),
    );
    itemService = ItemService(
      db,
      itemRepo,
      taxRepo,
      stockService,
      audit,
      clock: () => DateTime(2026, 12, 17, 10, 30),
    );
    Session.current = adminUser;
  });

  tearDown(() async {
    Session.current = null;
    await db.close();
  });

  test('create fixtures T-A to T-D with opening stock and sequential AX barcodes with gaps', () async {
    expect(await itemService.generateBarcode(), 'AX00000001');

    final ItemRow tA = await itemService.create(makeInput());
    expect(tA.barcode, 'AX00000001');
    expect(tA.stockQtyMilli, 10000);

    final List<StockMovementEntry> tAMovements = await itemService.movements(
      tA.id,
    );
    expect(tAMovements, hasLength(1));
    expect(tAMovements.first.movement.refType, 'opening');
    expect(tAMovements.first.movement.qtyInMilli, 10000);
    expect(tAMovements.first.balanceMilli, 10000);

    final ItemRow tB = await itemService.create(
      makeInput(
        name: 'T-B',
        code: 'TB',
        barcode: 'AX00000005',
        hsn: '5678',
        purchasePrice: 20000,
        sellingPrice: 25050,
        mrp: 25050,
        taxRateId: tax5Id,
        openingStockMilli: 20000,
      ),
    );
    expect(tB.barcode, 'AX00000005');

    // Empty barcode on next item skips existing AX00000005 -> AX00000006.
    final ItemRow tC = await itemService.create(
      makeInput(
        name: 'T-C',
        code: 'TC',
        hsn: '',
        purchasePrice: 500,
        sellingPrice: 1000,
        mrp: 1000,
        taxRateId: tax0Id,
        openingStockMilli: 100000,
      ),
    );
    expect(tC.barcode, 'AX00000006');
    expect(tC.hsn, '');

    final ItemRow tD = await itemService.create(
      makeInput(
        name: 'T-D',
        code: 'TD',
        hsn: '5678',
        unit: 'Kg',
        purchasePrice: 4000,
        sellingPrice: 9999,
        mrp: 9999,
        taxRateId: tax5Id,
        openingStockMilli: 12500,
      ),
    );
    expect(tD.stockQtyMilli, 12500);
    expect(tD.unit, 'Kg');
  });

  test('validates HSN by tax rate, units, prices, quantities, code, and barcode uniqueness', () async {
    await expectLater(
      itemService.create(makeInput(hsn: '12345', taxRateId: tax18Id)),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errInvalidHsn',
        ),
      ),
    );
    await expectLater(
      itemService.create(makeInput(hsn: '', taxRateId: tax5Id)),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errInvalidHsn',
        ),
      ),
    );
    // Non-empty bad HSN rejected even at 0% tax.
    await expectLater(
      itemService.create(makeInput(hsn: '12345', taxRateId: tax0Id)),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errInvalidHsn',
        ),
      ),
    );

    await expectLater(
      itemService.create(makeInput(unit: 'Ton')),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errInvalidUnit',
        ),
      ),
    );
    await expectLater(
      itemService.create(makeInput(sellingPrice: kMaxItemPricePaise + 1)),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errPriceTooHigh',
        ),
      ),
    );
    await expectLater(
      itemService.create(makeInput(openingStockMilli: kMaxItemQtyMilli + 1)),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errQtyTooHigh',
        ),
      ),
    );
    await expectLater(
      itemService.create(makeInput(barcode: 'B' * 41)),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errBarcodeTooLong',
        ),
      ),
    );

    final ItemRow first = await itemService.create(
      makeInput(name: 'First Item', code: 'SKU1', barcode: 'ScanMe1'),
    );
    await itemService.setActive(first.id, false);

    // Case-insensitive duplicate code rejected even against inactive item.
    await expectLater(
      itemService.create(
        makeInput(name: 'Second', code: 'sku1', barcode: 'Other1'),
      ),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errDuplicateItemCode',
        ),
      ),
    );

    // Exact duplicate barcode rejected even when inactive.
    await expectLater(
      itemService.create(
        makeInput(name: 'Third', code: null, barcode: 'ScanMe1'),
      ),
      throwsA(
        isA<AppException>()
            .having((AppException e) => e.key, 'key', 'errDuplicateBarcode')
            .having((AppException e) => e.params['item'], 'item', 'First Item'),
      ),
    );

    // Case-sensitive barcode allows different case.
    final ItemRow diffCase = await itemService.create(
      makeInput(name: 'Fourth', code: null, barcode: 'scanme1'),
    );
    expect(diffCase.barcode, 'scanme1');
  });

  test(
    'update keeps stock intact and writes audit entry on price/tax change',
    () async {
      final ItemRow created = await itemService.create(
        makeInput(openingStockMilli: 10000),
      );
      final ItemRow updated = await itemService.update(
        created.id,
        makeInput(
          name: 'T-A Updated',
          sellingPrice: 11500,
          taxRateId: tax5Id,
          openingStockMilli: 999000,
        ),
      );
      expect(updated.name, 'T-A Updated');
      expect(updated.sellingPrice, 11500);
      expect(updated.stockQtyMilli, 10000);

      final List<AuditLogRow> logs = await db.select(db.auditLog).get();
      final AuditLogRow updateLog = logs.lastWhere(
        (AuditLogRow l) => l.action == 'item_updated',
      );
      expect(
        jsonDecode(updateLog.oldJson!),
        containsPair('selling_price', 10000),
      );
      expect(
        jsonDecode(updateLog.newJson!),
        containsPair('selling_price', 11500),
      );
    },
  );

  test(
    'adjustStock, movements running balance newest first, and lowStock',
    () async {
      final ItemRow item = await itemService.create(
        makeInput(openingStockMilli: 10000, reorderLevelMilli: 7000),
      );

      await expectLater(
        itemService.adjustStock(item.id, 7000, '   '),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.key,
            'key',
            'errNoteRequired',
          ),
        ),
      );

      await itemService.adjustStock(item.id, 7000, 'Physical count');
      expect((await itemRepo.findById(item.id))!.stockQtyMilli, 7000);

      final List<StockMovementEntry> history = await itemService.movements(
        item.id,
      );
      expect(history, hasLength(2));
      // Newest first.
      expect(history.first.movement.refType, 'adjust');
      expect(history.first.movement.qtyOutMilli, 3000);
      expect(history.first.balanceMilli, 7000);
      expect(history.last.movement.refType, 'opening');
      expect(history.last.balanceMilli, 10000);

      // Stock 7000 <= reorder 7000 -> appears in lowStock.
      expect(
        (await itemService.lowStock()).map((ItemRow i) => i.id),
        contains(item.id),
      );

      await itemService.adjustStock(item.id, 8000, 'Found 1');
      expect(
        (await itemService.lowStock()).map((ItemRow i) => i.id),
        isNot(contains(item.id)),
      );

      // Item with reorder_level_milli == 0 never appears in lowStock.
      await itemService.create(
        makeInput(
          name: 'No Reorder',
          code: 'NR1',
          openingStockMilli: 0,
          reorderLevelMilli: 0,
        ),
      );
      expect(
        (await itemService.lowStock()).any(
          (ItemRow i) => i.name == 'No Reorder',
        ),
        isFalse,
      );
    },
  );

  test('search orders exact barcode first, escapes 50%, hides inactive unless activeOnly false', () async {
    final ItemRow itemA = await itemService.create(
      makeInput(name: 'Sugar 50% Discount', code: 'SUG1', barcode: '12345'),
    );
    final ItemRow itemB = await itemService.create(
      makeInput(name: '12345 Special Tea', code: 'TEA1', barcode: '99999'),
    );
    final ItemRow inactive = await itemService.create(
      makeInput(name: 'Old Sugar 50%', code: 'SUG2', barcode: '55555'),
    );
    await itemService.setActive(inactive.id, false);

    // Exact barcode 12345 comes first ahead of name match "12345 Special Tea".
    final List<ItemRow> byBarcode = await itemService.search('12345');
    expect(byBarcode.map((ItemRow r) => r.id).toList(), <int>[
      itemA.id,
      itemB.id,
    ]);

    // LIKE escaping: "50%" matches "Sugar 50% Discount", not "500".
    final ItemRow falseMatch = await itemService.create(
      makeInput(name: 'Sugar 500g', code: 'SUG500', barcode: '77777'),
    );
    final List<ItemRow> pctResults = await itemService.search('50%');
    expect(pctResults.map((ItemRow r) => r.id), contains(itemA.id));
    expect(pctResults.map((ItemRow r) => r.id), isNot(contains(falseMatch.id)));

    // Prefix on code matches case-insensitively.
    final List<ItemRow> byCodePrefix = await itemService.search('sug5');
    expect(byCodePrefix.map((ItemRow r) => r.id), <int>[falseMatch.id]);

    // Inactive item excluded when activeOnly true, included when false.
    final List<ItemRow> withInactive = await itemService.search(
      '50%',
      activeOnly: false,
    );
    expect(
      withInactive.map((ItemRow r) => r.id),
      containsAll(<int>[itemA.id, inactive.id]),
    );
  });

  test('permissions: User can read items but cannot create, update, setActive, or adjustStock', () async {
    final ItemRow item = await itemService.create(makeInput());

    Session.current = staffUser;
    expect(await itemService.search(''), hasLength(1));
    expect(await itemService.findByBarcode(item.barcode), isNotNull);
    expect(await itemService.lowStock(), isEmpty);
    expect(await itemService.movements(item.id), hasLength(1));

    await expectLater(
      itemService.create(makeInput(name: 'Blocked', code: 'B1')),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errNotAllowed',
        ),
      ),
    );
    await expectLater(
      itemService.update(item.id, makeInput(name: 'Blocked')),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errNotAllowed',
        ),
      ),
    );
    await expectLater(
      itemService.setActive(item.id, false),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errNotAllowed',
        ),
      ),
    );
    await expectLater(
      itemService.adjustStock(item.id, 1000, 'test'),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errNotAllowed',
        ),
      ),
    );

    Session.current = ownerUser;
    expect(await itemService.generateBarcode(), 'AX00000002');
  });

  test(
    'search across 10,000 generated items completes under 300 ms after warm-up',
    () async {
      await db.batch((Batch b) {
        b.insertAll(
          db.items,
          List<ItemsCompanion>.generate(10000, (int i) {
            final String code = 'C${i.toString().padLeft(5, '0')}';
            final String barcode = 'AX${(i + 1).toString().padLeft(8, '0')}';
            return ItemsCompanion.insert(
              name: 'Product Item $i',
              code: Value<String?>(code),
              barcode: barcode,
              hsn: '1234',
              unit: 'Nos',
              purchasePrice: 5000,
              sellingPrice: 10000,
              mrp: 10000,
              taxRateId: tax18Id,
              stockQtyMilli: const Value<int>(1000),
              createdAt: '2026-12-17T10:00:00',
            );
          }),
        );
      });

      // Warm up query planner / connection.
      await itemService.search('Item 500');

      final Stopwatch sw = Stopwatch()..start();
      final List<ItemRow> nameMatches = await itemService.search('Item 987');
      sw.stop();

      final List<ItemRow> codeMatches = await itemService.search('C0987');
      final List<ItemRow> barcodeMatches = await itemService.search(
        'AX00009876',
      );

      expect(nameMatches, isNotEmpty);
      expect(codeMatches, isNotEmpty);
      expect(barcodeMatches.first.barcode, 'AX00009876');
      stdout.writeln(
        '10,000-item search timing (post warm-up): ${sw.elapsedMilliseconds}ms',
      );
      expect(
        sw.elapsedMilliseconds,
        lessThan(300),
        reason: 'Measured ${sw.elapsedMilliseconds}ms for name search',
      );
    },
  );
}
