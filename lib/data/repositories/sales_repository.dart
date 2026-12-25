import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/sales_models.dart';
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

  /// Deletes all line items belonging to [invoiceId] (used during in-place edit).
  Future<void> deleteLinesByInvoiceId(int invoiceId) {
    return (_db.delete(_db.salesInvoiceItems)
          ..where(($SalesInvoiceItemsTable t) => t.invoiceId.equals(invoiceId)))
        .go();
  }

  /// Updates an existing active invoice's editable header fields (`invoiceNo`,
  /// `createdBy`, `createdAt`, and `status` remain unchanged).
  Future<SalesInvoiceRow> updateInvoice(
    int id, {
    required String invoiceDate,
    required int partyId,
    required int subtotal,
    required int discountTotal,
    required int taxableTotal,
    required int cgstTotal,
    required int sgstTotal,
    required int igstTotal,
    required int roundOff,
    required int grandTotal,
    required String paymentMode,
    required String notes,
  }) async {
    await (_db.update(
      _db.salesInvoices,
    )..where(($SalesInvoicesTable t) => t.id.equals(id))).write(
      SalesInvoicesCompanion(
        invoiceDate: Value<String>(invoiceDate),
        partyId: Value<int>(partyId),
        subtotal: Value<int>(subtotal),
        discountTotal: Value<int>(discountTotal),
        taxableTotal: Value<int>(taxableTotal),
        cgstTotal: Value<int>(cgstTotal),
        sgstTotal: Value<int>(sgstTotal),
        igstTotal: Value<int>(igstTotal),
        roundOff: Value<int>(roundOff),
        grandTotal: Value<int>(grandTotal),
        paymentMode: Value<String>(paymentMode),
        notes: Value<String>(notes),
      ),
    );
    return (await findById(id))!;
  }

  /// Marks an invoice as `cancelled`, keeping its number and lines intact.
  Future<void> markCancelled(
    int id, {
    required int cancelledBy,
    required String cancelledAt,
    required String notes,
  }) {
    return (_db.update(
      _db.salesInvoices,
    )..where(($SalesInvoicesTable t) => t.id.equals(id))).write(
      SalesInvoicesCompanion(
        status: const Value<String>('cancelled'),
        cancelledBy: Value<int?>(cancelledBy),
        cancelledAt: Value<String?>(cancelledAt),
        notes: Value<String>(notes),
      ),
    );
  }

  /// Queries sales invoices joined with customer metadata, ordered newest first.
  Future<List<InvoiceListRow>> listInvoices({
    String? from,
    String? to,
    String? search,
    String? status,
    int limit = 200,
  }) async {
    final StringBuffer sql = StringBuffer(
      'SELECT si.*, p.name AS party_name, p.gstin AS party_gstin '
      'FROM sales_invoices si '
      'INNER JOIN parties p ON p.id = si.party_id '
      'WHERE 1 = 1',
    );
    final List<Variable<Object>> vars = <Variable<Object>>[];

    final String? trimmedFrom = from?.trim();
    if (trimmedFrom != null && trimmedFrom.isNotEmpty) {
      sql.write(' AND si.invoice_date >= ?');
      vars.add(Variable<String>(trimmedFrom));
    }
    final String? trimmedTo = to?.trim();
    if (trimmedTo != null && trimmedTo.isNotEmpty) {
      sql.write(' AND si.invoice_date <= ?');
      vars.add(Variable<String>(trimmedTo));
    }
    final String? trimmedStatus = status?.trim();
    if (trimmedStatus != null && trimmedStatus.isNotEmpty) {
      sql.write(' AND si.status = ?');
      vars.add(Variable<String>(trimmedStatus));
    }
    final String? trimmedSearch = search?.trim();
    if (trimmedSearch != null && trimmedSearch.isNotEmpty) {
      final String pattern = '%${_escapeLike(trimmedSearch.toLowerCase())}%';
      sql.write(
        r" AND (LOWER(si.invoice_no) LIKE ? ESCAPE '\' "
        r"OR LOWER(p.name) LIKE ? ESCAPE '\')",
      );
      vars.add(Variable<String>(pattern));
      vars.add(Variable<String>(pattern));
    }

    sql.write(' ORDER BY si.invoice_date DESC, si.id DESC LIMIT ?');
    vars.add(Variable<int>(limit));

    final List<QueryRow> rows = await _db
        .customSelect(
          sql.toString(),
          variables: vars,
          readsFrom: <ResultSetImplementation<dynamic, dynamic>>{
            _db.salesInvoices,
            _db.parties,
          },
        )
        .get();

    return rows
        .map(
          (QueryRow r) => InvoiceListRow(
            invoice: _db.salesInvoices.map(r.data),
            partyName: r.read<String>('party_name'),
            partyGstin: r.read<String>('party_gstin'),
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

/// Provides the application [SalesRepository].
final Provider<SalesRepository> salesRepositoryProvider =
    Provider<SalesRepository>(
      (Ref ref) => SalesRepository(ref.watch(appDatabaseProvider)),
    );
