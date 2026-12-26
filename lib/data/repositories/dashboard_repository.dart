import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database.dart';
import '../providers.dart';
import '../../services/dashboard_models.dart';

/// Read-only SQL aggregates for [DashboardService] over active documents only.
class DashboardRepository {
  DashboardRepository(this._db);

  final AppDatabase _db;

  /// Sum of `grand_total`, `taxable_total`, and invoice count for active sales in [from]..[to].
  Future<({int total, int taxable, int count})> salesSummary(
    String from,
    String to,
  ) async {
    final QueryRow row = await _db
        .customSelect(
          'SELECT COALESCE(SUM(grand_total), 0) AS total, '
          'COALESCE(SUM(taxable_total), 0) AS taxable, '
          'COUNT(*) AS cnt '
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
      total: row.read<int>('total'),
      taxable: row.read<int>('taxable'),
      count: row.read<int>('cnt'),
    );
  }

  /// Sum of `grand_total` for active purchases in [from]..[to].
  Future<int> purchaseTotal(String from, String to) async {
    final QueryRow row = await _db
        .customSelect(
          'SELECT COALESCE(SUM(grand_total), 0) AS total '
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
    return row.read<int>('total');
  }

  /// Overflow-safe gross profit (`SUM(taxable) - SUM(rounded line cost)`) in [from]..[to].
  Future<int> grossProfit(String from, String to) async {
    final QueryRow row = await _db
        .customSelect(
          'SELECT COALESCE(SUM(l.taxable), 0) - COALESCE(SUM('
          '(l.qty_milli / 1000) * l.cost_price + '
          '((l.qty_milli % 1000) * l.cost_price + 500) / 1000'
          '), 0) AS profit '
          'FROM sales_invoice_items l '
          'INNER JOIN sales_invoices s ON s.id = l.invoice_id '
          "WHERE s.status = 'active' AND s.invoice_date BETWEEN ? AND ?",
          variables: <Variable<Object>>[
            Variable<String>(from),
            Variable<String>(to),
          ],
          readsFrom: <ResultSetImplementation<dynamic, dynamic>>{
            _db.salesInvoiceItems,
            _db.salesInvoices,
          },
        )
        .getSingle();
    return row.read<int>('profit');
  }

  /// Map of `invoice_date` -> sum of active `grand_total` in [from]..[to].
  Future<Map<String, int>> dailySalesTotals(String from, String to) async {
    final List<QueryRow> rows = await _db
        .customSelect(
          'SELECT invoice_date, COALESCE(SUM(grand_total), 0) AS total '
          'FROM sales_invoices '
          "WHERE status = 'active' AND invoice_date BETWEEN ? AND ? "
          'GROUP BY invoice_date',
          variables: <Variable<Object>>[
            Variable<String>(from),
            Variable<String>(to),
          ],
          readsFrom: <ResultSetImplementation<dynamic, dynamic>>{
            _db.salesInvoices,
          },
        )
        .get();
    return <String, int>{
      for (final QueryRow r in rows)
        r.read<String>('invoice_date'): r.read<int>('total'),
    };
  }

  /// Top 5 items by `SUM(line_total)` in [from]..[to], breaking ties by item name.
  Future<List<TopItem>> topSellingItems(String from, String to) async {
    final List<QueryRow> rows = await _db
        .customSelect(
          'SELECT l.item_name, SUM(l.qty_milli) AS qty, SUM(l.line_total) AS amt '
          'FROM sales_invoice_items l '
          'INNER JOIN sales_invoices s ON s.id = l.invoice_id '
          "WHERE s.status = 'active' AND s.invoice_date BETWEEN ? AND ? "
          'GROUP BY l.item_id '
          'ORDER BY amt DESC, l.item_name ASC '
          'LIMIT 5',
          variables: <Variable<Object>>[
            Variable<String>(from),
            Variable<String>(to),
          ],
          readsFrom: <ResultSetImplementation<dynamic, dynamic>>{
            _db.salesInvoiceItems,
            _db.salesInvoices,
          },
        )
        .get();
    return rows
        .map(
          (QueryRow r) => TopItem(
            name: r.read<String>('item_name'),
            qtyMilli: r.read<int>('qty'),
            amount: r.read<int>('amt'),
          ),
        )
        .toList();
  }
}

/// Provides the application [DashboardRepository].
final Provider<DashboardRepository> dashboardRepositoryProvider =
    Provider<DashboardRepository>(
      (Ref ref) => DashboardRepository(ref.watch(appDatabaseProvider)),
    );
