@Tags(<String>['perf'])
library;

import 'dart:io';

import 'package:axial_billing/core/pdf/pdf_fonts.dart';
import 'package:axial_billing/core/session/app_user.dart';
import 'package:axial_billing/core/session/role.dart';
import 'package:axial_billing/core/session/session.dart';
import 'package:axial_billing/data/database.dart';
import 'package:axial_billing/services/dashboard_service.dart';
import 'package:axial_billing/services/report_pdf_builder.dart';
import 'package:axial_billing/services/report_service.dart';
import 'package:drift/drift.dart' hide isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  test('20,000 sales invoices (60,000 lines), 5,000 purchases, and 2,000-row PDF stay within performance budgets', () async {
    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    addTearDown(() async {
      Session.current = null;
      await db.close();
    });

    await db
        .into(db.users)
        .insert(
          UsersCompanion.insert(
            id: const Value<int>(1),
            username: 'admin',
            passwordHash: 'pbkdf2\$1\$AA==\$AA==',
            fullName: 'Admin',
            role: 'admin',
            createdAt: '2026-11-23T10:00:00',
          ),
        );
    await db
        .into(db.company)
        .insert(
          CompanyCompanion.insert(
            id: const Value<int>(1),
            name: 'Test Shop',
            address: 'Kochi',
            phone: '',
            email: '',
            gstin: '32AAAAA0000A1Z5',
            stateCode: '32',
            stateName: 'Kerala',
            invoiceFooter: '',
          ),
        );
    final List<int> itemIds = <int>[];
    for (int i = 1; i <= 10; i++) {
      itemIds.add(
        await db
            .into(db.items)
            .insert(
              ItemsCompanion.insert(
                name: 'Perf Item $i',
                barcode: 'PF${i.toString().padLeft(8, '0')}',
                hsn: i.isEven ? '1234' : '5678',
                unit: 'Nos',
                purchasePrice: 5000,
                sellingPrice: 10000,
                mrp: 10000,
                taxRateId: 3, // 18%
                stockQtyMilli: const Value<int>(100000),
                reorderLevelMilli: Value<int>(i <= 3 ? 200000 : 0),
                createdAt: '2024-01-01T10:00:00',
              ),
            ),
      );
    }
    final int supId = await db
        .into(db.parties)
        .insert(
          PartiesCompanion.insert(
            type: 'supplier',
            name: 'Perf Supplier',
            phone: '',
            address: '',
            stateCode: '32',
            gstin: '',
          ),
        );
    final int custId = 1; // seeded Walk-in Customer

    final DateTime start = DateTime(2024, 1, 1);
    String isoAtOffset(int dayOffset) {
      final DateTime d = start.add(Duration(days: dayOffset % 1095));
      final String m = d.month.toString().padLeft(2, '0');
      final String day = d.day.toString().padLeft(2, '0');
      return '${d.year}-$m-$day';
    }

    // One batched insert covering 20,000 sales (60,000 lines) + 5,000 purchases over ~3 years.
    await db.batch((Batch b) {
      for (int i = 1; i <= 20000; i++) {
        final String dIso = isoAtOffset(i);
        b.insert(
          db.salesInvoices,
          SalesInvoicesCompanion.insert(
            id: Value<int>(i),
            invoiceNo: 'INV/PF/${i.toString().padLeft(6, '0')}',
            partyId: custId,
            invoiceDate: dIso,
            status: 'active',
            subtotal: 30000,
            discountTotal: 0,
            taxableTotal: 30000,
            cgstTotal: 2700,
            sgstTotal: 2700,
            igstTotal: 0,
            roundOff: 0,
            grandTotal: 35400,
            paymentMode: 'cash',
            notes: '',
            createdBy: 1,
            createdAt: '${dIso}T10:00:00',
          ),
        );
        for (int j = 0; j < 3; j++) {
          final int itemIdx = (i + j) % 10;
          b.insert(
            db.salesInvoiceItems,
            SalesInvoiceItemsCompanion.insert(
              invoiceId: i,
              itemId: itemIds[itemIdx],
              itemName: 'Perf Item ${itemIdx + 1}',
              hsn: (itemIdx + 1).isEven ? '1234' : '5678',
              unit: 'Nos',
              qtyMilli: 1000,
              rate: 10000,
              discount: 0,
              costPrice: 5000,
              taxPercentX100: 1800,
              taxable: 10000,
              cgst: 900,
              sgst: 900,
              igst: 0,
              lineTotal: 11800,
            ),
          );
        }
      }

      for (int i = 1; i <= 5000; i++) {
        final String dIso = isoAtOffset(i * 2);
        b.insert(
          db.purchaseInvoices,
          PurchaseInvoicesCompanion.insert(
            id: Value<int>(i),
            entryNo: 'PUR/PF/${i.toString().padLeft(6, '0')}',
            supplierId: supId,
            supplierInvoiceNo: 'SUP-$i',
            invoiceDate: dIso,
            status: 'active',
            subtotal: 5000,
            discountTotal: 0,
            taxableTotal: 5000,
            cgstTotal: 450,
            sgstTotal: 450,
            igstTotal: 0,
            roundOff: 0,
            grandTotal: 5900,
            notes: '',
            createdBy: 1,
            createdAt: '${dIso}T10:00:00',
          ),
        );
      }
    });

    Session.current = const AppUser(
      id: 1,
      username: 'admin',
      fullName: 'Admin',
      role: Role.admin,
      mustChangePassword: false,
    );
    final DashboardService dashboard = DashboardService(
      db,
      clock: () => DateTime(2026, 11, 23, 10, 0),
    );
    final ReportService reports = ReportService(db);

    // Warm-up calls before measuring.
    await dashboard.load();
    await reports.salesRegister('2026-11-01', '2026-11-30');
    await reports.purchaseRegister('2026-11-01', '2026-11-30');
    await reports.gstSummary('2026-11-01', '2026-11-30');
    await reports.hsnSummary('2026-11-01', '2026-11-30');

    final Stopwatch sw = Stopwatch()..start();
    await dashboard.load();
    final int dashMs = sw.elapsedMilliseconds;

    Future<int> measureMs(Future<Object?> Function() fn) async {
      sw
        ..reset()
        ..start();
      await fn();
      return sw.elapsedMilliseconds;
    }

    final int salesMonthMs = await measureMs(
      () => reports.salesRegister('2026-11-01', '2026-11-30'),
    );
    final int purMonthMs = await measureMs(
      () => reports.purchaseRegister('2026-11-01', '2026-11-30'),
    );
    final int gstMonthMs = await measureMs(
      () => reports.gstSummary('2026-11-01', '2026-11-30'),
    );
    final int hsnMonthMs = await measureMs(
      () => reports.hsnSummary('2026-11-01', '2026-11-30'),
    );

    final int salesYearMs = await measureMs(
      () => reports.salesRegister('2026-01-01', '2026-12-31'),
    );
    final int purYearMs = await measureMs(
      () => reports.purchaseRegister('2026-01-01', '2026-12-31'),
    );
    final int gstYearMs = await measureMs(
      () => reports.gstSummary('2026-01-01', '2026-12-31'),
    );
    final int hsnYearMs = await measureMs(
      () => reports.hsnSummary('2026-01-01', '2026-12-31'),
    );

    final pw.ThemeData theme = await PdfFonts.theme(
      loader: (String assetPath) async {
        final Uint8List bytes = await File(assetPath).readAsBytes();
        return ByteData.sublistView(bytes);
      },
    );
    final ReportTable pdfTable = ReportTable(
      id: 'sales-register',
      title: 'Sales Register',
      titleKey: 'reportsSalesRegister',
      columns: kSalesRegisterColumns,
      rows: List<List<Object?>>.generate(
        2000,
        (int i) => <Object?>[
          '2026-11-10',
          'INV/2026-27/${(i + 1).toString().padLeft(4, '0')}',
          'Customer $i',
          '',
          10000,
          900,
          900,
          0,
          11800,
        ],
      ),
      totals: const <Object?>[
        'Total',
        '',
        '',
        '',
        20000000,
        1800000,
        1800000,
        0,
        23600000,
      ],
    );
    final int pdfMs = await measureMs(
      () => buildReportPdf(pdfTable, null, '2026-11-01', '2026-11-30', theme),
    );

    debugPrint(
      'PERF_TIMINGS_MS: dashboard=$dashMs '
      'month=(sales=$salesMonthMs, purchase=$purMonthMs, gst=$gstMonthMs, hsn=$hsnMonthMs) '
      'year=(sales=$salesYearMs, purchase=$purYearMs, gst=$gstYearMs, hsn=$hsnYearMs) '
      'pdf2000=$pdfMs',
    );

    expect(dashMs, lessThan(1000));
    expect(salesMonthMs, lessThan(2000));
    expect(purMonthMs, lessThan(2000));
    expect(gstMonthMs, lessThan(2000));
    expect(hsnMonthMs, lessThan(2000));
    expect(salesYearMs, lessThan(2000));
    expect(purYearMs, lessThan(2000));
    expect(gstYearMs, lessThan(2000));
    expect(hsnYearMs, lessThan(2000));
    expect(pdfMs, lessThan(15000));
  });
}
