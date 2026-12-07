import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;

import 'tables/auth_tables.dart';
import 'tables/config_tables.dart';
import 'tables/inventory_log_tables.dart';
import 'tables/master_tables.dart';
import 'tables/purchase_tables.dart';
import 'tables/sales_tables.dart';

part 'database.g.dart';

/// Returns the local AXIAL data directory under `%APPDATA%\Axial`.
Future<Directory> axialDataDir() async {
  final String? appData = Platform.environment['APPDATA'];
  if (appData == null || appData.isEmpty) {
    throw StateError('APPDATA environment variable is not set.');
  }
  final Directory dir = Directory(p.join(appData, 'Axial'));
  if (!await dir.exists()) {
    await dir.create(recursive: true);
  }
  return dir;
}

/// Opens the local SQLite database file in a background isolate.
QueryExecutor openAxialConnection() {
  return LazyDatabase(() async {
    final Directory dir = await axialDataDir();
    return NativeDatabase.createInBackground(
      File(p.join(dir.path, 'axial.db')),
    );
  });
}

/// Local SQLite database for AXIAL Billing.
@DriftDatabase(
  tables: <Type>[
    Users,
    Company,
    Settings,
    TaxRates,
    Items,
    Parties,
    NumberSeries,
    SalesInvoices,
    SalesInvoiceItems,
    PurchaseInvoices,
    PurchaseInvoiceItems,
    StockMovements,
    AuditLog,
    BackupLog,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      await m.createAll();
      await _createIndexes();
    },
    beforeOpen: (OpeningDetails details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      await customStatement('PRAGMA journal_mode = WAL');
      await customStatement('PRAGMA synchronous = FULL');
    },
  );

  Future<void> _createIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_items_barcode ON items(barcode)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_items_name ON items(name)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_items_code ON items(code)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_sales_invoices_date '
      'ON sales_invoices(invoice_date)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_purchase_invoices_date '
      'ON purchase_invoices(invoice_date)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_stock_movements_item '
      'ON stock_movements(item_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_parties_phone ON parties(phone)',
    );
  }
}
