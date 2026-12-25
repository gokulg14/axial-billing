import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database.dart';
import '../providers.dart';

/// Persistence layer for `sales_invoices` and `sales_invoice_items`.
class SalesRepository {
  SalesRepository(this._db);

  final AppDatabase _db;

  /// Finds a sales invoice by [id], or `null` if missing.
  Future<SalesInvoiceRow?> findById(int id) {
    return (_db.select(
      _db.salesInvoices,
    )..where(($SalesInvoicesTable t) => t.id.equals(id))).getSingleOrNull();
  }

  /// Returns line items for [invoiceId] ordered by `id` ascending.
  Future<List<SalesInvoiceItemRow>> findLines(int invoiceId) {
    return (_db.select(_db.salesInvoiceItems)
          ..where(($SalesInvoiceItemsTable t) => t.invoiceId.equals(invoiceId))
          ..orderBy(<OrderingTerm Function($SalesInvoiceItemsTable)>[
            ($SalesInvoiceItemsTable t) => OrderingTerm.asc(t.id),
          ]))
        .get();
  }

  /// Returns the latest `invoice_date` among `active` sales invoices, or `null`.
  Future<String?> latestActiveDate() async {
    final List<QueryRow> rows = await _db
        .customSelect(
          "SELECT MAX(invoice_date) AS latest_date FROM sales_invoices WHERE status = 'active'",
          readsFrom: <ResultSetImplementation<dynamic, dynamic>>{
            _db.salesInvoices,
          },
        )
        .get();
    if (rows.isEmpty) {
      return null;
    }
    return rows.first.readNullable<String>('latest_date');
  }

  /// Inserts a sales invoice header and returns the stored row.
  Future<SalesInvoiceRow> insertInvoice(
    SalesInvoicesCompanion companion,
  ) async {
    final int id = await _db.into(_db.salesInvoices).insert(companion);
    return (await findById(id))!;
  }

  /// Inserts a sales invoice line item and returns the stored row.
  Future<SalesInvoiceItemRow> insertLine(
    SalesInvoiceItemsCompanion companion,
  ) async {
    final int id = await _db.into(_db.salesInvoiceItems).insert(companion);
    return (_db.select(
      _db.salesInvoiceItems,
    )..where(($SalesInvoiceItemsTable t) => t.id.equals(id))).getSingle();
  }
}

/// Provides the application [SalesRepository].
final Provider<SalesRepository> salesRepositoryProvider =
    Provider<SalesRepository>(
      (Ref ref) => SalesRepository(ref.watch(appDatabaseProvider)),
    );
