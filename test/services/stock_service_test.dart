import 'package:axial_billing/core/errors/app_exception.dart';
import 'package:axial_billing/core/session/app_user.dart';
import 'package:axial_billing/core/session/role.dart';
import 'package:axial_billing/core/session/session.dart';
import 'package:axial_billing/data/database.dart';
import 'package:axial_billing/data/repositories/item_repository.dart';
import 'package:axial_billing/data/repositories/stock_repository.dart';
import 'package:axial_billing/services/audit_service.dart';
import 'package:axial_billing/services/stock_service.dart';
import 'package:drift/drift.dart' hide isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late ItemRepository itemRepo;
  late StockRepository stockRepo;
  late AuditService audit;
  late StockService stockService;

  const AppUser ownerUser = AppUser(
    id: 1,
    username: 'owner',
    fullName: 'Owner',
    role: Role.owner,
    mustChangePassword: false,
  );
  const AppUser adminUser = AppUser(
    id: 2,
    username: 'admin',
    fullName: 'Admin',
    role: Role.admin,
    mustChangePassword: false,
  );

  Future<ItemRow> insertSampleItem({
    String name = 'Test Item',
    String barcode = 'AX00000001',
    int stockMilli = 2000,
  }) {
    return itemRepo.insert(
      ItemsCompanion.insert(
        name: name,
        code: const Value<String?>('T-1'),
        barcode: barcode,
        hsn: '1234',
        unit: 'Nos',
        purchasePrice: 5000,
        sellingPrice: 10000,
        mrp: 12000,
        taxRateId: 3,
        stockQtyMilli: Value<int>(stockMilli),
        reorderLevelMilli: const Value<int>(5000),
        createdAt: '2026-12-17T10:00:00',
      ),
    );
  }

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    itemRepo = ItemRepository(db);
    stockRepo = StockRepository(db);
    audit = AuditService(db, currentUserId: () => Session.current?.id);
    stockService = StockService(db, itemRepo, stockRepo, audit);
    Session.current = ownerUser;
  });

  tearDown(() async {
    Session.current = null;
    await db.close();
  });

  test('applyMovement rejects neither or both quantities > 0', () async {
    final ItemRow item = await insertSampleItem(stockMilli: 2000);

    await expectLater(
      stockService.applyMovement(
        itemId: item.id,
        date: '2026-12-17',
        refType: 'adjust',
      ),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errQtyZero',
        ),
      ),
    );

    await expectLater(
      stockService.applyMovement(
        itemId: item.id,
        date: '2026-12-17',
        qtyInMilli: 1000,
        qtyOutMilli: 1000,
        refType: 'adjust',
      ),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errQtyZero',
        ),
      ),
    );
  });

  test('applyMovement refuses negative result when allowNegative is false and permits it when true', () async {
    final ItemRow item = await insertSampleItem(
      name: 'Widget A',
      stockMilli: 2000,
    );

    await expectLater(
      stockService.applyMovement(
        itemId: item.id,
        date: '2026-12-17',
        qtyOutMilli: 3000,
        refType: 'sale',
        refId: 10,
      ),
      throwsA(
        isA<AppException>()
            .having((AppException e) => e.key, 'key', 'errNotEnoughStock')
            .having((AppException e) => e.params['item'], 'item', 'Widget A'),
      ),
    );
    expect((await itemRepo.findById(item.id))!.stockQtyMilli, 2000);
    expect(await stockRepo.listChronological(item.id), isEmpty);

    final int updated = await stockService.applyMovement(
      itemId: item.id,
      date: '2026-12-17',
      qtyOutMilli: 3000,
      refType: 'sale',
      refId: 10,
      allowNegative: true,
    );
    expect(updated, -1000);
    expect((await itemRepo.findById(item.id))!.stockQtyMilli, -1000);
    expect(await stockRepo.listChronological(item.id), hasLength(1));
  });

  test(
    'movement inside an outer transaction that throws is rolled back',
    () async {
      final ItemRow item = await insertSampleItem(stockMilli: 2000);

      await expectLater(
        db.transaction(() async {
          await stockService.applyMovement(
            itemId: item.id,
            date: '2026-12-17',
            qtyInMilli: 5000,
            refType: 'purchase',
            refId: 1,
          );
          expect((await itemRepo.findById(item.id))!.stockQtyMilli, 7000);
          throw StateError('Simulated purchase failure');
        }),
        throwsStateError,
      );

      expect((await itemRepo.findById(item.id))!.stockQtyMilli, 2000);
      expect(await stockRepo.listChronological(item.id), isEmpty);
    },
  );

  test('rebuildStockTotals requires Owner and fixes corrupted item totals with audit log', () async {
    final ItemRow item = await insertSampleItem(stockMilli: 0);
    await stockService.applyMovement(
      itemId: item.id,
      date: '2026-12-17',
      qtyInMilli: 10000,
      refType: 'opening',
    );
    await stockService.applyMovement(
      itemId: item.id,
      date: '2026-12-17',
      qtyOutMilli: 2500,
      refType: 'sale',
    );
    await itemRepo.setStockQtyMilli(item.id, 99999);

    Session.current = adminUser;
    await expectLater(
      stockService.rebuildStockTotals(),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errNotAllowed',
        ),
      ),
    );

    Session.current = ownerUser;
    final int changed = await stockService.rebuildStockTotals();
    expect(changed, 1);
    expect((await itemRepo.findById(item.id))!.stockQtyMilli, 7500);

    final List<AuditLogRow> logs = await db.select(db.auditLog).get();
    expect(
      logs.any((AuditLogRow row) => row.action == 'stock_totals_rebuilt'),
      isTrue,
    );
  });
}
