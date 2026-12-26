import 'dart:io';

import 'package:axial_billing/data/database.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test('all 14 tables exist after creation', () async {
    final List<QueryRow> rows = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'table' "
          "AND name NOT LIKE 'sqlite_%'",
        )
        .get();

    final Set<String> tableNames = rows
        .map((QueryRow r) => r.read<String>('name'))
        .toSet();

    expect(tableNames, <String>{
      'users',
      'company',
      'settings',
      'tax_rates',
      'items',
      'parties',
      'number_series',
      'sales_invoices',
      'sales_invoice_items',
      'purchase_invoices',
      'purchase_invoice_items',
      'stock_movements',
      'audit_log',
      'backup_log',
    });
  });

  test('all 7 required indexes exist in sqlite_master', () async {
    final List<QueryRow> rows = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'index' "
          "AND name NOT LIKE 'sqlite_%'",
        )
        .get();

    final Set<String> indexNames = rows
        .map((QueryRow r) => r.read<String>('name'))
        .toSet();

    expect(
      indexNames,
      containsAll(<String>[
        'idx_items_barcode',
        'idx_items_name',
        'idx_items_code',
        'idx_sales_invoices_date',
        'idx_purchase_invoices_date',
        'idx_stock_movements_item',
        'idx_parties_phone',
        'idx_sales_items_invoice',
        'idx_purchase_items_purchase',
        'idx_sales_status_date',
        'idx_purchase_status_date',
        'idx_stock_item_date',
      ]),
    );
  });

  test('foreign_keys pragma is enabled', () async {
    final QueryRow row = await db
        .customSelect('PRAGMA foreign_keys')
        .getSingle();
    expect(row.read<int>('foreign_keys'), 1);
  });

  test('duplicate barcode insert fails with unique constraint', () async {
    final int taxRateId = await db
        .into(db.taxRates)
        .insert(TaxRatesCompanion.insert(name: 'GST 18%', percentX100: 1800));

    await db
        .into(db.items)
        .insert(
          ItemsCompanion.insert(
            name: 'Item A',
            barcode: 'AX00000001',
            hsn: '1234',
            unit: 'Nos',
            purchasePrice: 5000,
            sellingPrice: 10000,
            mrp: 11000,
            taxRateId: taxRateId,
            createdAt: '2026-11-23T10:00:00',
          ),
        );

    await expectLater(
      db
          .into(db.items)
          .insert(
            ItemsCompanion.insert(
              name: 'Item B',
              barcode: 'AX00000001',
              hsn: '5678',
              unit: 'Nos',
              purchasePrice: 6000,
              sellingPrice: 12000,
              mrp: 13000,
              taxRateId: taxRateId,
              createdAt: '2026-11-23T10:01:00',
            ),
          ),
      throwsA(isA<SqliteException>()),
    );
  });

  test(
    'file-backed database enables WAL mode, foreign_keys, and synchronous FULL',
    () async {
      final Directory tempDir = await Directory.systemTemp.createTemp(
        'axial_db_test_',
      );
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final AppDatabase fileDb = AppDatabase(
        NativeDatabase(File(p.join(tempDir.path, 'test.db'))),
      );
      try {
        final QueryRow walRow = await fileDb
            .customSelect('PRAGMA journal_mode')
            .getSingle();
        expect(walRow.read<String>('journal_mode').toLowerCase(), 'wal');

        final QueryRow fkRow = await fileDb
            .customSelect('PRAGMA foreign_keys')
            .getSingle();
        expect(fkRow.read<int>('foreign_keys'), 1);

        final QueryRow syncRow = await fileDb
            .customSelect('PRAGMA synchronous')
            .getSingle();
        // SQLite synchronous=FULL is integer 2.
        expect(syncRow.read<int>('synchronous'), 2);
      } finally {
        await fileDb.close();
      }
    },
  );
}
