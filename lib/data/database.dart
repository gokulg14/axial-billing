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
      await seedDefaults();
      await _createReportIndexes();
    },
  );

  /// Inserts starter party, tax rates, and default settings if missing.
  Future<void> seedDefaults() async {
    final List<PartyRow> walkIns = await (select(
      parties,
    )..where(($PartiesTable t) => t.isWalkin.equals(1))).get();
    if (walkIns.isEmpty) {
      await into(parties).insert(
        PartiesCompanion.insert(
          type: 'customer',
          name: 'Walk-in Customer',
          phone: '',
          address: '',
          stateCode: '',
          gstin: '',
          isWalkin: const Value<int>(1),
        ),
      );
    }

    final List<TaxRateRow> existingRates = await select(taxRates).get();
    if (existingRates.isEmpty) {
      await batch((Batch b) {
        b.insertAll(taxRates, <TaxRatesCompanion>[
          TaxRatesCompanion.insert(name: 'GST 0%', percentX100: 0),
          TaxRatesCompanion.insert(name: 'GST 5%', percentX100: 500),
          TaxRatesCompanion.insert(name: 'GST 18%', percentX100: 1800),
        ]);
      });
    }

    const Map<String, String> defaultSettings = <String, String>{
      'prices_include_tax': '0',
      'allow_negative_stock': '0',
      'discount_mode': 'percent',
      'round_off': '1',
      'purchase_by_user': '0',
      'language': 'en',
      'idle_lock_minutes': '0',
      'receipt_width_mm': '80',
      'sales_prefix': 'INV',
      'purchase_prefix': 'PUR',
      'default_invoice_printer': '',
      'default_receipt_printer': '',
      'default_label_printer': '',
      'backup_folder': '',
      'invoice_language': 'en',
      'print_after_save_type': 'a4',
      'label_columns': '3',
      'label_rows': '8',
      'label_width_mm': '70',
      'label_height_mm': '37',
      'label_margin_top_mm': '4.5',
      'label_margin_left_mm': '0',
      'label_gap_x_mm': '0',
      'label_gap_y_mm': '0',
      'support_name': '',
      'support_phone': '',
      'demo_safety_path': '',
    };

    await batch((Batch b) {
      for (final MapEntry<String, String> entry in defaultSettings.entries) {
        b.insert(
          settings,
          SettingsCompanion.insert(key: entry.key, value: entry.value),
          mode: InsertMode.insertOrIgnore,
        );
      }
    });
  }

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

  Future<void> _createReportIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_sales_items_invoice '
      'ON sales_invoice_items(invoice_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_purchase_items_purchase '
      'ON purchase_invoice_items(purchase_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_sales_status_date '
      'ON sales_invoices(status, invoice_date)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_purchase_status_date '
      'ON purchase_invoices(status, invoice_date)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_stock_item_date '
      'ON stock_movements(item_id, move_date)',
    );
  }
}
