import 'package:drift/drift.dart';

import 'master_tables.dart';

/// Immutable stock ledger movements in milli-units.
@DataClassName('StockMovementRow')
class StockMovements extends Table {
  @override
  String get tableName => 'stock_movements';

  IntColumn get id => integer().autoIncrement()();
  IntColumn get itemId => integer().references(Items, #id)();
  TextColumn get moveDate => text()();
  IntColumn get qtyInMilli => integer().withDefault(const Constant(0))();
  IntColumn get qtyOutMilli => integer().withDefault(const Constant(0))();
  TextColumn get refType => text()();
  IntColumn get refId => integer().nullable()();
  TextColumn get note => text()();
}

/// Append-only audit trail for user actions.
@DataClassName('AuditLogRow')
class AuditLog extends Table {
  @override
  String get tableName => 'audit_log';

  IntColumn get id => integer().autoIncrement()();
  IntColumn get userId => integer().nullable()();
  TextColumn get action => text()();
  TextColumn get entity => text()();
  IntColumn get entityId => integer().nullable()();
  TextColumn get oldJson => text().nullable()();
  TextColumn get newJson => text().nullable()();
  TextColumn get createdAt => text()();
}

/// History of database backup and restore operations.
@DataClassName('BackupLogRow')
class BackupLog extends Table {
  @override
  String get tableName => 'backup_log';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get path => text()();
  TextColumn get backupType => text()();
  TextColumn get status => text()();
  TextColumn get createdAt => text()();
}
