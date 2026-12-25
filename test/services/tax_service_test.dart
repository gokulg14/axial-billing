import 'package:axial_billing/core/errors/app_exception.dart';
import 'package:axial_billing/core/utils/money.dart';
import 'package:axial_billing/services/tax_models.dart';
import 'package:axial_billing/services/tax_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const TaxService tax = TaxService();

  group('M5 Part A TaxService test vectors', () {
    test('1: qty 2, rate 100.00, no discount, 18% exclusive, same state', () {
      final LineResult r = tax.calcLine(
        const LineInput(
          qtyMilli: 2000,
          rate: 10000,
          discountMode: DiscountMode.percent,
          discountValue: 0,
          taxPercentX100: 1800,
        ),
        pricesIncludeTax: false,
        sameState: true,
      );
      expect(r.gross, 20000);
      expect(r.discount, 0);
      expect(r.taxable, 20000);
      expect(r.tax, 3600);
      expect(r.cgst, 1800);
      expect(r.sgst, 1800);
      expect(r.igst, 0);
      expect(r.total, 23600);
    });

    test('2: qty 2, rate 100.00, no discount, 18% exclusive, other state', () {
      final LineResult r = tax.calcLine(
        const LineInput(
          qtyMilli: 2000,
          rate: 10000,
          discountMode: DiscountMode.percent,
          discountValue: 0,
          taxPercentX100: 1800,
        ),
        pricesIncludeTax: false,
        sameState: false,
      );
      expect(r.cgst, 0);
      expect(r.sgst, 0);
      expect(r.igst, 3600);
      expect(r.total, 23600);
    });

    test('3: qty 1, rate 118.00, 18% inclusive, same state', () {
      final LineResult r = tax.calcLine(
        const LineInput(
          qtyMilli: 1000,
          rate: 11800,
          discountMode: DiscountMode.percent,
          discountValue: 0,
          taxPercentX100: 1800,
        ),
        pricesIncludeTax: true,
        sameState: true,
      );
      expect(r.taxable, 10000);
      expect(r.tax, 1800);
      expect(r.cgst, 900);
      expect(r.sgst, 900);
      expect(r.igst, 0);
      expect(r.total, 11800);
    });

    test('4: qty 3, rate 99.99, discount 10%, 5% exclusive, same state', () {
      final LineResult r = tax.calcLine(
        const LineInput(
          qtyMilli: 3000,
          rate: 9999,
          discountMode: DiscountMode.percent,
          discountValue: 1000,
          taxPercentX100: 500,
        ),
        pricesIncludeTax: false,
        sameState: true,
      );
      expect(r.gross, 29997);
      expect(r.discount, 3000);
      expect(r.taxable, 26997);
      expect(r.tax, 1350);
      expect(r.cgst, 675);
      expect(r.sgst, 675);
      expect(r.total, 28347);
    });

    test(
      '5: taxable 101 paise at 5% exclusive, same state (odd tax paise)',
      () {
        final LineResult r = tax.calcLine(
          const LineInput(
            qtyMilli: 1000,
            rate: 101,
            discountMode: DiscountMode.percent,
            discountValue: 0,
            taxPercentX100: 500,
          ),
          pricesIncludeTax: false,
          sameState: true,
        );
        expect(r.tax, 5);
        expect(r.cgst, 2);
        expect(r.sgst, 3);
        expect(r.total, 106);
      },
    );

    test('6: qty 1.5, rate 33.33, no tax (4999.5 rounds half up)', () {
      final LineResult r = tax.calcLine(
        const LineInput(
          qtyMilli: 1500,
          rate: 3333,
          discountMode: DiscountMode.percent,
          discountValue: 0,
          taxPercentX100: 0,
        ),
        pricesIncludeTax: false,
        sameState: true,
      );
      expect(r.gross, 5000);
      expect(r.total, 5000);
    });

    test('7: invoice of test 4 with round off on', () {
      final LineResult line4 = tax.calcLine(
        const LineInput(
          qtyMilli: 3000,
          rate: 9999,
          discountMode: DiscountMode.percent,
          discountValue: 1000,
          taxPercentX100: 500,
        ),
        pricesIncludeTax: false,
        sameState: true,
      );
      final InvoiceTotals totals = tax.calcInvoice(<LineResult>[
        line4,
      ], roundOff: true);
      expect(
        totals.taxableTotal + totals.cgst + totals.sgst + totals.igst,
        28347,
      );
      expect(totals.grandTotal, 28300);
      expect(totals.roundOff, -47);
    });

    test('8: invoice of test 1 with round off on', () {
      final LineResult line1 = tax.calcLine(
        const LineInput(
          qtyMilli: 2000,
          rate: 10000,
          discountMode: DiscountMode.percent,
          discountValue: 0,
          taxPercentX100: 1800,
        ),
        pricesIncludeTax: false,
        sameState: true,
      );
      final InvoiceTotals totals = tax.calcInvoice(<LineResult>[
        line1,
      ], roundOff: true);
      expect(totals.grandTotal, 23600);
      expect(totals.roundOff, 0);
    });

    test('9: discount larger than gross throws AppException', () {
      expect(
        () => tax.calcLine(
          const LineInput(
            qtyMilli: 1000,
            rate: 1000,
            discountMode: DiscountMode.amount,
            discountValue: 1001,
            taxPercentX100: 1800,
          ),
          pricesIncludeTax: false,
          sameState: true,
        ),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.key,
            'key',
            'errDiscountTooHigh',
          ),
        ),
      );
      expect(
        () => tax.calcLine(
          const LineInput(
            qtyMilli: 1000,
            rate: 1000,
            discountMode: DiscountMode.percent,
            discountValue: 10001,
            taxPercentX100: 1800,
          ),
          pricesIncludeTax: false,
          sameState: true,
        ),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.key,
            'key',
            'errDiscountTooHigh',
          ),
        ),
      );
    });

    test('10: isSameState returns true for null or empty party state', () {
      expect(tax.isSameState('32', null), isTrue);
      expect(tax.isSameState('32', ''), isTrue);
      expect(tax.isSameState('32', '32'), isTrue);
    });

    test('11: isSameState returns false for different state', () {
      expect(tax.isSameState('32', '33'), isFalse);
    });
  });

  group('Additional TaxService and divRoundHalfUp tests', () {
    test('12: qty 2, rate 11800, 10% discount, 18% inclusive, same state', () {
      final LineResult r = tax.calcLine(
        const LineInput(
          qtyMilli: 2000,
          rate: 11800,
          discountMode: DiscountMode.percent,
          discountValue: 1000,
          taxPercentX100: 1800,
        ),
        pricesIncludeTax: true,
        sameState: true,
      );
      expect(r.gross, 23600);
      expect(r.discount, 2360);
      expect(r.taxable, 18000);
      expect(r.tax, 3240);
      expect(r.cgst, 1620);
      expect(r.sgst, 1620);
      expect(r.total, 21240);
    });

    test('13: qty 0.125, rate 8000, 5% exclusive, same state', () {
      final LineResult r = tax.calcLine(
        const LineInput(
          qtyMilli: 125,
          rate: 8000,
          discountMode: DiscountMode.percent,
          discountValue: 0,
          taxPercentX100: 500,
        ),
        pricesIncludeTax: false,
        sameState: true,
      );
      expect(r.gross, 1000);
      expect(r.tax, 50);
      expect(r.cgst, 25);
      expect(r.sgst, 25);
      expect(r.total, 1050);
    });

    test(
      '14: qty 1, rate 10000, amount discount 2500, 18% exclusive, same state',
      () {
        final LineResult r = tax.calcLine(
          const LineInput(
            qtyMilli: 1000,
            rate: 10000,
            discountMode: DiscountMode.amount,
            discountValue: 2500,
            taxPercentX100: 1800,
          ),
          pricesIncludeTax: false,
          sameState: true,
        );
        expect(r.taxable, 7500);
        expect(r.tax, 1350);
        expect(r.cgst, 675);
        expect(r.sgst, 675);
        expect(r.total, 8850);
      },
    );

    test('15: 0% tax line, qty 1, rate 5000', () {
      final LineResult r = tax.calcLine(
        const LineInput(
          qtyMilli: 1000,
          rate: 5000,
          discountMode: DiscountMode.percent,
          discountValue: 0,
          taxPercentX100: 0,
        ),
        pricesIncludeTax: false,
        sameState: true,
      );
      expect(r.tax, 0);
      expect(r.cgst, 0);
      expect(r.sgst, 0);
      expect(r.total, 5000);
    });

    test(
      '16: round off +50 at .50, -49 at .49, and off leaves raw unchanged',
      () {
        const LineResult fifty = LineResult(
          gross: 10050,
          discount: 0,
          taxable: 10050,
          tax: 0,
          cgst: 0,
          sgst: 0,
          igst: 0,
          total: 10050,
        );
        final InvoiceTotals up = tax.calcInvoice(<LineResult>[
          fifty,
        ], roundOff: true);
        expect(up.grandTotal, 10100);
        expect(up.roundOff, 50);

        const LineResult fortyNine = LineResult(
          gross: 10049,
          discount: 0,
          taxable: 10049,
          tax: 0,
          cgst: 0,
          sgst: 0,
          igst: 0,
          total: 10049,
        );
        final InvoiceTotals down = tax.calcInvoice(<LineResult>[
          fortyNine,
        ], roundOff: true);
        expect(down.grandTotal, 10000);
        expect(down.roundOff, -49);

        final InvoiceTotals disabled = tax.calcInvoice(<LineResult>[
          fifty,
        ], roundOff: false);
        expect(disabled.grandTotal, 10050);
        expect(disabled.roundOff, 0);
      },
    );

    test(
      '17: invoice of lines from vectors 1 and 4 (same state), roundOff on',
      () {
        final LineResult l1 = tax.calcLine(
          const LineInput(
            qtyMilli: 2000,
            rate: 10000,
            discountMode: DiscountMode.percent,
            discountValue: 0,
            taxPercentX100: 1800,
          ),
          pricesIncludeTax: false,
          sameState: true,
        );
        final LineResult l4 = tax.calcLine(
          const LineInput(
            qtyMilli: 3000,
            rate: 9999,
            discountMode: DiscountMode.percent,
            discountValue: 1000,
            taxPercentX100: 500,
          ),
          pricesIncludeTax: false,
          sameState: true,
        );
        final InvoiceTotals totals = tax.calcInvoice(<LineResult>[
          l1,
          l4,
        ], roundOff: true);
        expect(totals.subtotal, 49997);
        expect(totals.discountTotal, 3000);
        expect(totals.taxableTotal, 46997);
        expect(totals.cgst, 2475);
        expect(totals.sgst, 2475);
        expect(totals.igst, 0);
        expect(totals.grandTotal, 51900);
        expect(totals.roundOff, -47);
      },
    );

    test('18: qtyMilli 9999999999 with rate 1000000000 throws errAmountTooHigh without overflow', () {
      expect(
        () => tax.calcLine(
          const LineInput(
            qtyMilli: 9999999999,
            rate: 1000000000,
            discountMode: DiscountMode.percent,
            discountValue: 0,
            taxPercentX100: 1800,
          ),
          pricesIncludeTax: false,
          sameState: true,
        ),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.key,
            'key',
            'errAmountTooHigh',
          ),
        ),
      );
    });

    test('19: divRoundHalfUp computes exact integer rounding and rejects bad inputs', () {
      expect(divRoundHalfUp(5, 2), 3);
      expect(divRoundHalfUp(4, 2), 2);
      expect(divRoundHalfUp(1, 3), 0);
      expect(divRoundHalfUp(2, 3), 1);
      expect(divRoundHalfUp(0, 7), 0);
      expect(() => divRoundHalfUp(-1, 2), throwsArgumentError);
      expect(() => divRoundHalfUp(5, 0), throwsArgumentError);
      expect(() => divRoundHalfUp(5, -2), throwsArgumentError);
    });

    test(
      'invoice grand total over 1000000000000 paise throws errAmountTooHigh',
      () {
        final List<LineResult> hugeLines = List<LineResult>.generate(
          11,
          (_) => const LineResult(
            gross: 100000000000,
            discount: 0,
            taxable: 100000000000,
            tax: 0,
            cgst: 0,
            sgst: 0,
            igst: 0,
            total: 100000000000,
          ),
        );
        expect(
          () => tax.calcInvoice(hugeLines, roundOff: false),
          throwsA(
            isA<AppException>().having(
              (AppException e) => e.key,
              'key',
              'errAmountTooHigh',
            ),
          ),
        );
      },
    );
  });
}
