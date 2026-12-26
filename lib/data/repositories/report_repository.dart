import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database.dart';
import '../providers.dart';

/// Read-only SQL reporting queries returning active document aggregates and registers.
class ReportRepository {
  ReportRepository(this._db);

  final AppDatabase _db;

  /// Active sales invoices joined with customer party name/GSTIN in [from]..[to] ordered by date, id.
  Future<List<QueryRow>> salesRegisterRows(String from, String to) {
    return _db
        .customSelect(
          'SELECT s.invoice_date, s.invoice_no, p.name AS party_name, p.gstin, '
          's.taxable_total, s.cgst_total, s.sgst_total, s.igst_total, s.grand_total '
          'FROM sales_invoices s '
          'INNER JOIN parties p ON p.id = s.party_id '
          "WHERE s.status = 'active' AND s.invoice_date BETWEEN ? AND ? "
          'ORDER BY s.invoice_date ASC, s.id ASC',
          variables: <Variable<Object>>[
            Variable<String>(from),
            Variable<String>(to),
          ],
          readsFrom: <ResultSetImplementation<dynamic, dynamic>>{
            _db.salesInvoices,
            _db.parties,
          },
        )
        .get();
  }

  /// Active purchase invoices joined with supplier party name/GSTIN in [from]..[to] ordered by date, id.
  Future<List<QueryRow>> purchaseRegisterRows(String from, String to) {
    return _db
        .customSelect(
          'SELECT p.invoice_date, p.entry_no, pr.name AS supplier_name, '
          'p.supplier_invoice_no, pr.gstin, p.taxable_total, p.cgst_total, '
          'p.sgst_total, p.igst_total, p.grand_total '
          'FROM purchase_invoices p '
          'INNER JOIN parties pr ON pr.id = p.supplier_id '
          "WHERE p.status = 'active' AND p.invoice_date BETWEEN ? AND ? "
          'ORDER BY p.invoice_date ASC, p.id ASC',
          variables: <Variable<Object>>[
            Variable<String>(from),
            Variable<String>(to),
          ],
          readsFrom: <ResultSetImplementation<dynamic, dynamic>>{
            _db.purchaseInvoices,
            _db.parties,
          },
        )
        .get();
  }

  /// Output GST totals across active sales invoices in [from]..[to].
  Future<({int cgst, int sgst, int igst})> outputTaxTotals(
    String from,
    String to,
  ) async {
    final QueryRow row = await _db
        .customSelect(
          'SELECT COALESCE(SUM(cgst_total), 0) AS cgst, '
          'COALESCE(SUM(sgst_total), 0) AS sgst, '
          'COALESCE(SUM(igst_total), 0) AS igst '
          'FROM sales_invoices '
          "WHERE status = 'active' AND invoice_date BETWEEN ? AND ?",
          variables: <Variable<Object>>[
            Variable<String>(from),
            Variable<String>(to),
          ],
          readsFrom: <ResultSetImplementation<dynamic, dynamic>>{
            _db.salesInvoices,
          },
        )
        .getSingle();
    return (
      cgst: row.read<int>('cgst'),
      sgst: row.read<int>('sgst'),
      igst: row.read<int>('igst'),
    );
  }

  /// Input GST totals across active purchase invoices in [from]..[to].
  Future<({int cgst, int sgst, int igst})> inputTaxTotals(
    String from,
    String to,
  ) async {
    final QueryRow row = await _db
        .customSelect(
          'SELECT COALESCE(SUM(cgst_total), 0) AS cgst, '
          'COALESCE(SUM(sgst_total), 0) AS sgst, '
          'COALESCE(SUM(igst_total), 0) AS igst '
          'FROM purchase_invoices '
          "WHERE status = 'active' AND invoice_date BETWEEN ? AND ?",
          variables: <Variable<Object>>[
            Variable<String>(from),
            Variable<String>(to),
          ],
          readsFrom: <ResultSetImplementation<dynamic, dynamic>>{
            _db.purchaseInvoices,
          },
        )
        .getSingle();
    return (
      cgst: row.read<int>('cgst'),
      sgst: row.read<int>('sgst'),
      igst: row.read<int>('igst'),
    );
  }

  /// Active sales lines grouped by HSN, unit, and tax percent with char(31)-delimited item names.
  Future<List<QueryRow>> hsnSummaryRows(String from, String to) {
    return _db
        .customSelect(
          'SELECT l.hsn, '
          '(SELECT GROUP_CONCAT(item_name, char(31)) '
          ' FROM (SELECT DISTINCT l2.item_name '
          '       FROM sales_invoice_items l2 '
          '       INNER JOIN sales_invoices s2 ON s2.id = l2.invoice_id '
          "       WHERE s2.status = 'active' "
          '         AND s2.invoice_date BETWEEN ? AND ? '
          '         AND l2.hsn = l.hsn '
          '         AND l2.unit = l.unit '
          '         AND l2.tax_percent_x100 = l.tax_percent_x100 '
          '       ORDER BY l2.item_name COLLATE BINARY)) AS item_names_raw, '
          'l.unit, SUM(l.qty_milli) AS total_qty, l.tax_percent_x100, '
          'SUM(l.taxable) AS taxable, SUM(l.cgst) AS cgst, '
          'SUM(l.sgst) AS sgst, SUM(l.igst) AS igst, '
          'SUM(l.cgst + l.sgst + l.igst) AS total_tax '
          'FROM sales_invoice_items l '
          'INNER JOIN sales_invoices s ON s.id = l.invoice_id '
          "WHERE s.status = 'active' AND s.invoice_date BETWEEN ? AND ? "
          'GROUP BY l.hsn, l.unit, l.tax_percent_x100 '
          'ORDER BY l.hsn ASC, l.unit ASC, l.tax_percent_x100 ASC',
          variables: <Variable<Object>>[
            Variable<String>(from),
            Variable<String>(to),
            Variable<String>(from),
            Variable<String>(to),
          ],
          readsFrom: <ResultSetImplementation<dynamic, dynamic>>{
            _db.salesInvoiceItems,
            _db.salesInvoices,
          },
        )
        .get();
  }
}

/// Provides the application [ReportRepository].
final Provider<ReportRepository> reportRepositoryProvider =
    Provider<ReportRepository>(
      (Ref ref) => ReportRepository(ref.watch(appDatabaseProvider)),
    );
