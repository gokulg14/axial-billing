import 'package:axial_billing/core/pdf/print_strings.dart';
import 'package:axial_billing/data/database.dart';
import 'package:axial_billing/services/print/invoice_layout.dart';
import 'package:axial_billing/services/print/receipt_layout.dart';
import 'package:axial_billing/services/sales_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const CompanyRow companyWithGstin = CompanyRow(
    id: 1,
    name: 'Test Shop',
    address: 'MG Road, Kochi',
    phone: '9876543210',
    email: 'shop@test.com',
    gstin: '32AAAAA0000A1Z5',
    stateCode: '32',
    stateName: 'Kerala',
    logoPath: '/tmp/logo.png',
    invoiceFooter: 'Thank you!',
    appName: 'AXIAL',
    appLogoPath: null,
  );

  const CompanyRow companyNoGstin = CompanyRow(
    id: 1,
    name: 'No GST Shop',
    address: 'Calicut',
    phone: '',
    email: '',
    gstin: '',
    stateCode: '32',
    stateName: 'Kerala',
    logoPath: null,
    invoiceFooter: '',
    appName: 'AXIAL',
    appLogoPath: null,
  );

  const PartyRow walkIn = PartyRow(
    id: 1,
    type: 'customer',
    name: 'Walk-in Customer',
    phone: '',
    address: 'Ignored',
    stateCode: '',
    gstin: '',
    isWalkin: 1,
    isActive: 1,
  );

  const PartyRow b2bInterState = PartyRow(
    id: 3,
    type: 'customer',
    name: 'Meera Traders',
    phone: '9123456789',
    address: 'Chennai',
    stateCode: '33',
    gstin: '33BBBBB1111B1Z6',
    isWalkin: 0,
    isActive: 1,
  );

  test('InvoiceLayoutBuilder builds stored intra-state/walk-in/tax-summary, IGST, title, place of supply, round-off, and cancelled states', () {
    final PrintStrings strings = PrintStrings.forLanguage('en');

    // Intra-state with 2 tax slabs (18% and 5%), round-off 0, walk-in customer.
    const InvoiceDetail intraWalkIn = InvoiceDetail(
      invoice: SalesInvoiceRow(
        id: 1,
        invoiceNo: 'INV/2026-27/0001',
        partyId: 1,
        invoiceDate: '2026-11-23',
        status: 'active',
        subtotal: 30000,
        discountTotal: 1000,
        taxableTotal: 29000,
        cgstTotal: 2050,
        sgstTotal: 2050,
        igstTotal: 0,
        roundOff: 0,
        grandTotal: 33100,
        paymentMode: 'cash',
        notes: '',
        createdBy: 1,
        createdAt: '2026-11-23T10:00:00',
        cancelledBy: null,
        cancelledAt: null,
      ),
      lines: <SalesInvoiceItemRow>[
        SalesInvoiceItemRow(
          id: 1,
          invoiceId: 1,
          itemId: 1,
          itemName: 'T-A',
          hsn: '1234',
          unit: 'Nos',
          qtyMilli: 2000,
          rate: 10000,
          discount: 1000,
          costPrice: 5000,
          taxPercentX100: 1800,
          taxable: 19000,
          cgst: 1710,
          sgst: 1710,
          igst: 0,
          lineTotal: 22420,
        ),
        SalesInvoiceItemRow(
          id: 2,
          invoiceId: 1,
          itemId: 2,
          itemName: 'T-B',
          hsn: '5678',
          unit: 'Kg',
          qtyMilli: 1250,
          rate: 8000,
          discount: 0,
          costPrice: 4000,
          taxPercentX100: 500,
          taxable: 10000,
          cgst: 250,
          sgst: 250,
          igst: 0,
          lineTotal: 10500,
        ),
        SalesInvoiceItemRow(
          id: 3,
          invoiceId: 1,
          itemId: 3,
          itemName: 'T-A2',
          hsn: '1234',
          unit: 'Nos',
          qtyMilli: 100,
          rate: 1000,
          discount: 0,
          costPrice: 500,
          taxPercentX100: 1800,
          taxable: 0,
          cgst: 90,
          sgst: 90,
          igst: 0,
          lineTotal: 180,
        ),
      ],
      party: walkIn,
    );

    final InvoiceLayout l1 = InvoiceLayoutBuilder.fromDetail(
      intraWalkIn,
      companyWithGstin,
      'Kerala',
      strings,
    );
    expect(l1.title, 'TAX INVOICE');
    expect(l1.hasGstin, isTrue);
    expect(l1.dateDisplay, '23/11/2026');
    expect(l1.placeOfSupply, 'Kerala'); // fallback when walk-in state empty
    expect(l1.customer.name, 'Walk-in Customer');
    expect(l1.customer.address, isEmpty);
    expect(l1.customer.phone, isEmpty);
    expect(l1.customer.gstin, isEmpty);
    expect(l1.totals.isInterState, isFalse);
    expect(l1.totals.showRoundOff, isFalse);
    expect(l1.hasAnyDiscount, isTrue);
    expect(l1.isCancelled, isFalse);

    // Tax summary sorted ascending by rate (5% then 18%) and sums equal header totals.
    expect(l1.taxSummary.map((r) => r.taxPercentX100).toList(), <int>[
      500,
      1800,
    ]);
    final int sumTaxable = l1.taxSummary.fold(0, (s, r) => s + r.taxable);
    final int sumCgst = l1.taxSummary.fold(0, (s, r) => s + r.cgst);
    final int sumSgst = l1.taxSummary.fold(0, (s, r) => s + r.sgst);
    expect(sumTaxable, l1.totals.taxable);
    expect(sumCgst, l1.totals.cgst);
    expect(sumSgst, l1.totals.sgst);

    // Inter-state B2B cancelled invoice with company without GSTIN and non-zero roundOff.
    const InvoiceDetail interCancelled = InvoiceDetail(
      invoice: SalesInvoiceRow(
        id: 2,
        invoiceNo: 'INV/2026-27/0002',
        partyId: 3,
        invoiceDate: '2026-11-24',
        status: 'cancelled',
        subtotal: 10000,
        discountTotal: 0,
        taxableTotal: 10000,
        cgstTotal: 0,
        sgstTotal: 0,
        igstTotal: 1800,
        roundOff: 0 - 10,
        grandTotal: 11790,
        paymentMode: 'upi',
        notes: '[Cancelled: test]',
        createdBy: 1,
        createdAt: '2026-11-24T10:00:00',
        cancelledBy: 1,
        cancelledAt: '2026-11-24T11:00:00',
      ),
      lines: <SalesInvoiceItemRow>[
        SalesInvoiceItemRow(
          id: 4,
          invoiceId: 2,
          itemId: 1,
          itemName: 'T-A',
          hsn: '1234',
          unit: 'Nos',
          qtyMilli: 1000,
          rate: 10000,
          discount: 0,
          costPrice: 5000,
          taxPercentX100: 1800,
          taxable: 10000,
          cgst: 0,
          sgst: 0,
          igst: 1800,
          lineTotal: 11800,
        ),
      ],
      party: b2bInterState,
    );

    final InvoiceLayout l2 = InvoiceLayoutBuilder.fromDetail(
      interCancelled,
      companyNoGstin,
      'Kerala',
      strings,
    );
    expect(l2.title, 'INVOICE');
    expect(l2.hasGstin, isFalse);
    expect(l2.placeOfSupply, 'Tamil Nadu');
    expect(l2.customer.gstin, '33BBBBB1111B1Z6');
    expect(l2.customer.address, 'Chennai');
    expect(l2.totals.isInterState, isTrue);
    expect(l2.totals.showRoundOff, isTrue);
    expect(l2.hasAnyDiscount, isFalse);
    expect(l2.isCancelled, isTrue);
    expect(l2.paymentMode, 'UPI');
  });

  test('ReceiptLayoutBuilder copies stored figures, hides walk-in customer name, and honours widthMm', () {
    final PrintStrings strings = PrintStrings.forLanguage('en');
    const InvoiceDetail detailWalkIn = InvoiceDetail(
      invoice: SalesInvoiceRow(
        id: 1,
        invoiceNo: 'INV/2026-27/0001',
        partyId: 1,
        invoiceDate: '2026-11-23',
        status: 'active',
        subtotal: 20000,
        discountTotal: 0,
        taxableTotal: 20000,
        cgstTotal: 1800,
        sgstTotal: 1800,
        igstTotal: 0,
        roundOff: 0,
        grandTotal: 23600,
        paymentMode: 'cash',
        notes: '',
        createdBy: 1,
        createdAt: '2026-11-23T10:00:00',
      ),
      lines: <SalesInvoiceItemRow>[
        SalesInvoiceItemRow(
          id: 1,
          invoiceId: 1,
          itemId: 1,
          itemName: 'T-A',
          hsn: '1234',
          unit: 'Nos',
          qtyMilli: 2000,
          rate: 10000,
          discount: 0,
          costPrice: 5000,
          taxPercentX100: 1800,
          taxable: 20000,
          cgst: 1800,
          sgst: 1800,
          igst: 0,
          lineTotal: 23600,
        ),
      ],
      party: walkIn,
    );

    final ReceiptLayout r58 = ReceiptLayoutBuilder.fromDetail(
      detailWalkIn,
      companyWithGstin,
      strings,
      widthMm: 58,
    );
    expect(r58.widthMm, 58);
    expect(r58.customerName, isNull);
    expect(r58.isInterState, isFalse);
    expect(r58.showRoundOff, isFalse);
    expect(r58.items.single.qtyText, '2 Nos');
    expect(r58.total, 23600);

    final ReceiptLayout r80 = ReceiptLayoutBuilder.fromDetail(
      InvoiceDetail(
        invoice: detailWalkIn.invoice.copyWith(
          cgstTotal: 0,
          sgstTotal: 0,
          igstTotal: 1800,
          roundOff: 10,
        ),
        lines: detailWalkIn.lines,
        party: b2bInterState,
      ),
      companyWithGstin,
      strings,
    );
    expect(r80.widthMm, 80);
    expect(r80.customerName, 'Meera Traders');
    expect(r80.isInterState, isTrue);
    expect(r80.showRoundOff, isTrue);
  });
}
