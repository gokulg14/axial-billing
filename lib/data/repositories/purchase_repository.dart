import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database.dart';
import '../providers.dart';

/// Persistence layer for `purchase_invoices` and `purchase_invoice_items`.
class PurchaseRepository {
  PurchaseRepository(this._db);

  final AppDatabase _db;

  /// Finds a purchase entry by [id], or `null` if missing.
  Future<PurchaseInvoiceRow?> findById(int id) {
    return (_db.select(
      _db.purchaseInvoices,
    )..where(($PurchaseInvoicesTable t) => t.id.equals(id))).getSingleOrNull();
  }

  /// Returns line items for [purchaseId] ordered by `id` ascending.
  Future<List<PurchaseInvoiceItemRow>> findLines(int purchaseId) {
    return (_db.select(_db.purchaseInvoiceItems)
          ..where(
            ($PurchaseInvoiceItemsTable t) => t.purchaseId.equals(purchaseId),
          )
          ..orderBy(<OrderingTerm Function($PurchaseInvoiceItemsTable)>[
            ($PurchaseInvoiceItemsTable t) => OrderingTerm.asc(t.id),
          ]))
        .get();
  }

  /// Returns the latest `invoice_date` among `active` purchase invoices, or `null`.
  Future<String?> latestActiveDate() async {
    final List<QueryRow> rows = await _db
        .customSelect(
          "SELECT MAX(invoice_date) AS latest_date FROM purchase_invoices WHERE status = 'active'",
          readsFrom: <ResultSetImplementation<dynamic, dynamic>>{
            _db.purchaseInvoices,
          },
        )
        .get();
    if (rows.isEmpty) {
      return null;
    }
    return rows.first.readNullable<String>('latest_date');
  }

  /// Inserts a purchase invoice header and returns the stored row.
  Future<PurchaseInvoiceRow> insertPurchase(
    PurchaseInvoicesCompanion companion,
  ) async {
    final int id = await _db.into(_db.purchaseInvoices).insert(companion);
    return (await findById(id))!;
  }

  /// Inserts a purchase invoice line item and returns the stored row.
  Future<PurchaseInvoiceItemRow> insertLine(
    PurchaseInvoiceItemsCompanion companion,
  ) async {
    final int id = await _db.into(_db.purchaseInvoiceItems).insert(companion);
    return (_db.select(
      _db.purchaseInvoiceItems,
    )..where(($PurchaseInvoiceItemsTable t) => t.id.equals(id))).getSingle();
  }

  /// Deletes all line items belonging to [purchaseId] (used during in-place edit).
  Future<void> deleteLinesByPurchaseId(int purchaseId) {
    return (_db.delete(_db.purchaseInvoiceItems)..where(
          ($PurchaseInvoiceItemsTable t) => t.purchaseId.equals(purchaseId),
        ))
        .go();
  }

  /// Updates an active purchase invoice header (`entryNo`, `createdBy`, `createdAt`, `status` preserved).
  Future<PurchaseInvoiceRow> updatePurchase(
    int id, {
    required int supplierId,
    required String supplierInvoiceNo,
    required String invoiceDate,
    required int subtotal,
    required int discountTotal,
    required int taxableTotal,
    required int cgstTotal,
    required int sgstTotal,
    required int igstTotal,
    required int roundOff,
    required int grandTotal,
    required String notes,
  }) async {
    await (_db.update(
      _db.purchaseInvoices,
    )..where(($PurchaseInvoicesTable t) => t.id.equals(id))).write(
      PurchaseInvoicesCompanion(
        supplierId: Value<int>(supplierId),
        supplierInvoiceNo: Value<String>(supplierInvoiceNo),
        invoiceDate: Value<String>(invoiceDate),
        subtotal: Value<int>(subtotal),
        discountTotal: Value<int>(discountTotal),
        taxableTotal: Value<int>(taxableTotal),
        cgstTotal: Value<int>(cgstTotal),
        sgstTotal: Value<int>(sgstTotal),
        igstTotal: Value<int>(igstTotal),
        roundOff: Value<int>(roundOff),
        grandTotal: Value<int>(grandTotal),
        notes: Value<String>(notes),
      ),
    );
    return (await findById(id))!;
  }

  /// Marks a purchase as `cancelled`, keeping its entry number and lines intact.
  Future<void> markCancelled(
    int id, {
    required int cancelledBy,
    required String cancelledAt,
    required String notes,
  }) {
    return (_db.update(
      _db.purchaseInvoices,
    )..where(($PurchaseInvoicesTable t) => t.id.equals(id))).write(
      PurchaseInvoicesCompanion(
        status: const Value<String>('cancelled'),
        cancelledBy: Value<int?>(cancelledBy),
        cancelledAt: Value<String?>(cancelledAt),
        notes: Value<String>(notes),
      ),
    );
  }
}

/// Provides the application [PurchaseRepository].
final Provider<PurchaseRepository> purchaseRepositoryProvider =
    Provider<PurchaseRepository>(
      (Ref ref) => PurchaseRepository(ref.watch(appDatabaseProvider)),
    );
