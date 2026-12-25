import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database.dart';
import '../providers.dart';
import '../../services/purchase_models.dart';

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

  /// Returns whether an active purchase for [supplierId] already uses [supplierInvoiceNo] (case-insensitive, trimmed).
  Future<bool> supplierInvoiceExists(
    int supplierId,
    String supplierInvoiceNo, {
    int? exceptId,
  }) async {
    final String normalized = supplierInvoiceNo.trim().toLowerCase();
    if (normalized.isEmpty) {
      return false;
    }
    final StringBuffer sql = StringBuffer(
      'SELECT 1 AS found FROM purchase_invoices pi '
      "WHERE pi.supplier_id = ? AND pi.status = 'active' "
      'AND LOWER(TRIM(pi.supplier_invoice_no)) = ?',
    );
    final List<Variable<Object>> vars = <Variable<Object>>[
      Variable<int>(supplierId),
      Variable<String>(normalized),
    ];
    if (exceptId != null) {
      sql.write(' AND pi.id != ?');
      vars.add(Variable<int>(exceptId));
    }
    sql.write(' LIMIT 1');
    final List<QueryRow> rows = await _db
        .customSelect(
          sql.toString(),
          variables: vars,
          readsFrom: <ResultSetImplementation<dynamic, dynamic>>{
            _db.purchaseInvoices,
          },
        )
        .get();
    return rows.isNotEmpty;
  }

  /// Lists purchase rows joined with supplier name/GSTIN, newest first.
  Future<List<PurchaseListRow>> listPurchases({
    String? from,
    String? to,
    String? search,
    String? status,
    int limit = 200,
  }) async {
    final StringBuffer sql = StringBuffer(
      'SELECT pi.*, p.name AS supplier_name, p.gstin AS supplier_gstin '
      'FROM purchase_invoices pi '
      'INNER JOIN parties p ON p.id = pi.supplier_id '
      'WHERE 1 = 1',
    );
    final List<Variable<Object>> vars = <Variable<Object>>[];

    final String? trimmedFrom = from?.trim();
    if (trimmedFrom != null && trimmedFrom.isNotEmpty) {
      sql.write(' AND pi.invoice_date >= ?');
      vars.add(Variable<String>(trimmedFrom));
    }
    final String? trimmedTo = to?.trim();
    if (trimmedTo != null && trimmedTo.isNotEmpty) {
      sql.write(' AND pi.invoice_date <= ?');
      vars.add(Variable<String>(trimmedTo));
    }
    final String? trimmedStatus = status?.trim();
    if (trimmedStatus != null && trimmedStatus.isNotEmpty) {
      sql.write(' AND pi.status = ?');
      vars.add(Variable<String>(trimmedStatus));
    }
    final String? trimmedSearch = search?.trim();
    if (trimmedSearch != null && trimmedSearch.isNotEmpty) {
      final String pattern = '%${_escapeLike(trimmedSearch.toLowerCase())}%';
      sql.write(
        r" AND (LOWER(pi.entry_no) LIKE ? ESCAPE '\' "
        r"OR LOWER(p.name) LIKE ? ESCAPE '\' "
        r"OR LOWER(pi.supplier_invoice_no) LIKE ? ESCAPE '\')",
      );
      vars.add(Variable<String>(pattern));
      vars.add(Variable<String>(pattern));
      vars.add(Variable<String>(pattern));
    }

    sql.write(' ORDER BY pi.invoice_date DESC, pi.id DESC LIMIT ?');
    vars.add(Variable<int>(limit));

    final List<QueryRow> rows = await _db
        .customSelect(
          sql.toString(),
          variables: vars,
          readsFrom: <ResultSetImplementation<dynamic, dynamic>>{
            _db.purchaseInvoices,
            _db.parties,
          },
        )
        .get();

    return rows
        .map(
          (QueryRow r) => PurchaseListRow(
            purchase: _db.purchaseInvoices.map(r.data),
            supplierName: r.read<String>('supplier_name'),
            supplierGstin: r.read<String>('supplier_gstin'),
          ),
        )
        .toList();
  }

  static String _escapeLike(String input) {
    return input
        .replaceAll(r'\', r'\\')
        .replaceAll('%', r'\%')
        .replaceAll('_', r'\_');
  }
}

/// Provides the application [PurchaseRepository].
final Provider<PurchaseRepository> purchaseRepositoryProvider =
    Provider<PurchaseRepository>(
      (Ref ref) => PurchaseRepository(ref.watch(appDatabaseProvider)),
    );
