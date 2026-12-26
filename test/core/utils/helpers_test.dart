import 'package:axial_billing/core/errors/app_exception.dart';
import 'package:axial_billing/core/session/role.dart';
import 'package:axial_billing/core/utils/dates.dart';
import 'package:axial_billing/core/utils/money.dart';
import 'package:axial_billing/core/utils/qty.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('money helpers', () {
    test('formatRupees formats zero, Indian grouping, and negative values', () {
      expect(formatRupees(0), '0.00');
      expect(formatRupees(99), '0.99');
      expect(formatRupees(12345678), '1,23,456.78');
      expect(formatRupees(100000000), '10,00,000.00');
      expect(formatRupees(-5050), '-50.50');
      expect(formatRupees(-12345678), '-1,23,456.78');
    });

    test('parseRupees parses valid amounts and throws AppException on invalid input', () {
      expect(parseRupees('1,234.5'), 123450);
      expect(parseRupees('0.99'), 99);
      expect(parseRupees('-50.50'), -5050);
      expect(() => parseRupees('abc'), throwsA(isA<AppException>()));
      expect(() => parseRupees(''), throwsA(isA<AppException>()));
      expect(() => parseRupees('12.345'), throwsA(isA<AppException>()));
    });

    test('paiseToPlain formats without grouping', () {
      expect(paiseToPlain(123456), '1234.56');
      expect(paiseToPlain(-5), '-0.05');
      expect(paiseToPlain(0), '0.00');
    });

    test('roundHalfUp rounds halves away from zero', () {
      expect(roundHalfUp(2.5), 3);
      expect(roundHalfUp(2.4), 2);
      expect(roundHalfUp(-2.5), -3);
      expect(roundHalfUp(-2.4), -2);
      expect(roundHalfUp(0), 0);
    });
  });

  group('quantity helpers', () {
    test('formatQty strips trailing zeros', () {
      expect(formatQty(1500), '1.5');
      expect(formatQty(2000), '2');
      expect(formatQty(0), '0');
      expect(formatQty(125), '0.125');
      expect(qtyToPlain(1500), '1.5');
    });

    test('parseQty converts decimal strings to thousandths', () {
      expect(parseQty('0.125'), 125);
      expect(parseQty('1.5'), 1500);
      expect(parseQty('2'), 2000);
      expect(() => parseQty(''), throwsA(isA<AppException>()));
      expect(() => parseQty('1.2345'), throwsA(isA<AppException>()));
    });
  });

  group('date helpers', () {
    test('isoDate and displayDate format dates cleanly', () {
      expect(isoDate(DateTime(2026, 11, 23)), '2026-11-23');
      expect(displayDate('2026-11-23'), '23/11/2026');
      expect(() => displayDate('23/11/2026'), throwsA(isA<AppException>()));
    });

    test('financialYearLabel maps April-March Indian financial years', () {
      expect(financialYearLabel(DateTime(2026, 11, 23)), '2026-27');
      expect(financialYearLabel(DateTime(2027, 3, 31)), '2026-27');
      expect(financialYearLabel(DateTime(2027, 4, 1)), '2027-28');
    });

    test('previousFinancialYearStart and financialYearBounds handle 31 March and 1 April', () {
      expect(
        previousFinancialYearStart(DateTime(2026, 3, 31)),
        DateTime(2024, 4, 1),
      );
      expect(
        previousFinancialYearStart(DateTime(2026, 4, 1)),
        DateTime(2025, 4, 1),
      );
      expect(financialYearBounds(DateTime(2026, 3, 31)), (
        start: DateTime(2025, 4, 1),
        end: DateTime(2026, 3, 31),
      ));
      expect(financialYearBounds(DateTime(2026, 4, 1)), (
        start: DateTime(2026, 4, 1),
        end: DateTime(2027, 3, 31),
      ));
    });

    test('DateRange helpers cover today, month, January->December lastMonth, and FY bounds', () {
      final DateTime jan5 = DateTime(2027, 1, 5);
      expect(todayRange(jan5).from, '2027-01-05');
      expect(todayRange(jan5).to, '2027-01-05');
      expect(thisMonthRange(jan5).from, '2027-01-01');
      expect(thisMonthRange(jan5).to, '2027-01-31');
      expect(lastMonthRange(jan5).from, '2026-12-01');
      expect(lastMonthRange(jan5).to, '2026-12-31');
      expect(thisFinancialYearRange(jan5).from, '2026-04-01');
      expect(thisFinancialYearRange(jan5).to, '2027-01-05');

      // Leap-year February & May FY start checks.
      expect(thisMonthRange(DateTime(2028, 2, 10)).to, '2028-02-29');
      expect(lastMonthRange(DateTime(2026, 3, 15)).to, '2026-02-28');
      expect(thisFinancialYearRange(DateTime(2026, 5, 1)).from, '2026-04-01');
      expect(isValidIsoDate('2026-11-23'), isTrue);
      expect(isValidIsoDate('2026-02-29'), isFalse);
      expect(isValidIsoDate('23/11/2026'), isFalse);
    });
  });

  test('Role.fromName parses known roles and defaults to user', () {
    expect(Role.fromName('owner'), Role.owner);
    expect(Role.fromName('ADMIN'), Role.admin);
    expect(Role.fromName('user'), Role.user);
    expect(Role.fromName('unknown'), Role.user);
  });
}
