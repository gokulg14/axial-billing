import 'package:axial_billing/data/database.dart';
import 'package:axial_billing/services/audit_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test(
    'AuditService.log stores action, entity, JSON payloads, and hook userId',
    () async {
      int? activeUserId = 7;
      final AuditService service = AuditService(
        db,
        currentUserId: () => activeUserId,
      );

      await service.log(
        'item_updated',
        'items',
        42,
        oldJson: '{"price":1000}',
        newJson: '{"price":1200}',
      );

      activeUserId = null;
      await service.log('startup_check', 'system', null);

      final List<AuditLogRow> rows = await db.select(db.auditLog).get();
      expect(rows, hasLength(2));

      expect(rows[0].userId, 7);
      expect(rows[0].action, 'item_updated');
      expect(rows[0].entity, 'items');
      expect(rows[0].entityId, 42);
      expect(rows[0].oldJson, '{"price":1000}');
      expect(rows[0].newJson, '{"price":1200}');
      expect(
        rows[0].createdAt,
        matches(RegExp(r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}$')),
      );

      expect(rows[1].userId, isNull);
      expect(rows[1].entityId, isNull);
    },
  );

  test(
    'AuditService.log joins caller transaction and rolls back on error',
    () async {
      final AuditService service = AuditService(db, currentUserId: () => 1);

      await expectLater(
        db.transaction(() async {
          await service.log('will_rollback', 'items', 99);
          throw StateError('simulated failure');
        }),
        throwsA(isA<StateError>()),
      );

      expect(await db.select(db.auditLog).get(), isEmpty);
    },
  );
}
