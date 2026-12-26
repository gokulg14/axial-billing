import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/errors/app_exception.dart';
import '../core/session/permission.dart';
import '../core/session/session.dart';
import '../core/utils/dates.dart';
import '../data/database.dart';
import '../data/providers.dart';
import '../data/repositories/report_repository.dart';
import 'report_models.dart';

export 'report_models.dart';

/// Builds the four GST/register reports across active documents only.
class ReportService {
  ReportService(AppDatabase db, {ReportRepository? reportRepo})
    : _repo = reportRepo ?? ReportRepository(db);

  final ReportRepository _repo;

  static final String _sep = String.fromCharCode(31);

  ({String from, String to}) _validateRange(String from, String to) {
    final String f = from.trim();
    final String t = to.trim();
    if (!isValidIsoDate(f) || !isValidIsoDate(t) || f.compareTo(t) > 0) {
      throw const AppException(
        'Invalid date range.',
        key: 'errInvalidDateRange',
      );
    }
    return (from: f, to: t);
  }

  /// Active sales register for [from]..[to] inclusive. Needs [Permission.viewSalesRegister].
  Future<ReportTable> salesRegister(String from, String to) async {
    Session.requirePermission(Permission.viewSalesRegister);
    final ({String from, String to}) range = _validateRange(from, to);
    final List<QueryRow> raw = await _repo.salesRegisterRows(
      range.from,
      range.to,
    );

    int sumTaxable = 0;
    int sumCgst = 0;
    int sumSgst = 0;
    int sumIgst = 0;
    int sumTotal = 0;
    final List<List<Object?>> rows = <List<Object?>>[];
    for (final QueryRow r in raw) {
      final int taxable = r.read<int>('taxable_total');
      final int cgst = r.read<int>('cgst_total');
      final int sgst = r.read<int>('sgst_total');
      final int igst = r.read<int>('igst_total');
      final int total = r.read<int>('grand_total');
      sumTaxable += taxable;
      sumCgst += cgst;
      sumSgst += sgst;
      sumIgst += igst;
      sumTotal += total;
      rows.add(<Object?>[
        r.read<String>('invoice_date'),
        r.read<String>('invoice_no'),
        r.read<String>('party_name'),
        r.read<String>('gstin'),
        taxable,
        cgst,
        sgst,
        igst,
        total,
      ]);
    }

    return ReportTable(
      id: 'sales-register',
      title: 'Sales Register',
      titleKey: 'reportsSalesRegister',
      columns: kSalesRegisterColumns,
      rows: rows,
      totals: <Object?>[
        'Total',
        '',
        '',
        '',
        sumTaxable,
        sumCgst,
        sumSgst,
        sumIgst,
        sumTotal,
      ],
    );
  }

  /// Active purchase register for [from]..[to] inclusive. Needs [Permission.viewPurchaseRegister].
  Future<ReportTable> purchaseRegister(String from, String to) async {
    Session.requirePermission(Permission.viewPurchaseRegister);
    final ({String from, String to}) range = _validateRange(from, to);
    final List<QueryRow> raw = await _repo.purchaseRegisterRows(
      range.from,
      range.to,
    );

    int sumTaxable = 0;
    int sumCgst = 0;
    int sumSgst = 0;
    int sumIgst = 0;
    int sumTotal = 0;
    final List<List<Object?>> rows = <List<Object?>>[];
    for (final QueryRow r in raw) {
      final int taxable = r.read<int>('taxable_total');
      final int cgst = r.read<int>('cgst_total');
      final int sgst = r.read<int>('sgst_total');
      final int igst = r.read<int>('igst_total');
      final int total = r.read<int>('grand_total');
      sumTaxable += taxable;
      sumCgst += cgst;
      sumSgst += sgst;
      sumIgst += igst;
      sumTotal += total;
      rows.add(<Object?>[
        r.read<String>('invoice_date'),
        r.read<String>('entry_no'),
        r.read<String>('supplier_name'),
        r.read<String>('supplier_invoice_no'),
        r.read<String>('gstin'),
        taxable,
        cgst,
        sgst,
        igst,
        total,
      ]);
    }

    return ReportTable(
      id: 'purchase-register',
      title: 'Purchase Register',
      titleKey: 'reportsPurchaseRegister',
      columns: kPurchaseRegisterColumns,
      rows: rows,
      totals: <Object?>[
        'Total',
        '',
        '',
        '',
        '',
        sumTaxable,
        sumCgst,
        sumSgst,
        sumIgst,
        sumTotal,
      ],
    );
  }

  /// Output vs Input GST summary (CGST, SGST, IGST, Total) for [from]..[to]. Needs [Permission.viewGstReports].
  Future<ReportTable> gstSummary(String from, String to) async {
    Session.requirePermission(Permission.viewGstReports);
    final ({String from, String to}) range = _validateRange(from, to);
    final ({int cgst, int sgst, int igst}) outTax = await _repo.outputTaxTotals(
      range.from,
      range.to,
    );
    final ({int cgst, int sgst, int igst}) inTax = await _repo.inputTaxTotals(
      range.from,
      range.to,
    );
    final int outSum = outTax.cgst + outTax.sgst + outTax.igst;
    final int inSum = inTax.cgst + inTax.sgst + inTax.igst;

    return ReportTable(
      id: 'gst-summary',
      title: 'GST Summary',
      titleKey: 'reportsGstSummary',
      columns: kGstSummaryColumns,
      rows: <List<Object?>>[
        <Object?>['CGST', outTax.cgst, inTax.cgst, outTax.cgst - inTax.cgst],
        <Object?>['SGST', outTax.sgst, inTax.sgst, outTax.sgst - inTax.sgst],
        <Object?>['IGST', outTax.igst, inTax.igst, outTax.igst - inTax.igst],
        <Object?>['Total', outSum, inSum, outSum - inSum],
      ],
    );
  }

  /// Active sales HSN summary grouped by HSN, unit, and tax rate for [from]..[to]. Needs [Permission.viewGstReports].
  Future<ReportTable> hsnSummary(String from, String to) async {
    Session.requirePermission(Permission.viewGstReports);
    final ({String from, String to}) range = _validateRange(from, to);
    final List<QueryRow> raw = await _repo.hsnSummaryRows(range.from, range.to);

    int sumQty = 0;
    int sumTaxable = 0;
    int sumCgst = 0;
    int sumSgst = 0;
    int sumIgst = 0;
    int sumTotalTax = 0;
    final List<List<Object?>> rows = <List<Object?>>[];

    for (final QueryRow r in raw) {
      final int qty = r.read<int>('total_qty');
      final int taxable = r.read<int>('taxable');
      final int cgst = r.read<int>('cgst');
      final int sgst = r.read<int>('sgst');
      final int igst = r.read<int>('igst');
      final int totalTax = r.read<int>('total_tax');
      sumQty += qty;
      sumTaxable += taxable;
      sumCgst += cgst;
      sumSgst += sgst;
      sumIgst += igst;
      sumTotalTax += totalTax;

      rows.add(<Object?>[
        r.read<String>('hsn'),
        _formatHsnItems(r.readNullable<String>('item_names_raw')),
        r.read<String>('unit'),
        qty,
        r.read<int>('tax_percent_x100'),
        taxable,
        cgst,
        sgst,
        igst,
        totalTax,
      ]);
    }

    return ReportTable(
      id: 'hsn-summary',
      title: 'HSN Summary',
      titleKey: 'reportsHsnSummary',
      columns: kHsnSummaryColumns,
      rows: rows,
      totals: <Object?>[
        'Total',
        '',
        '',
        sumQty,
        null,
        sumTaxable,
        sumCgst,
        sumSgst,
        sumIgst,
        sumTotalTax,
      ],
    );
  }

  String _formatHsnItems(String? rawNames) {
    if (rawNames == null || rawNames.isEmpty) {
      return '';
    }
    final List<String> names =
        rawNames.split(_sep).where((String s) => s.isNotEmpty).toList()..sort();
    final String joined = names.join(', ');
    return joined.length > 60 ? '${joined.substring(0, 60)}...' : joined;
  }
}

/// Provides the application [ReportService].
final Provider<ReportService> reportServiceProvider = Provider<ReportService>(
  (Ref ref) => ReportService(
    ref.watch(appDatabaseProvider),
    reportRepo: ref.watch(reportRepositoryProvider),
  ),
);
