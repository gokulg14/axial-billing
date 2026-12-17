import 'package:axial_billing/core/india/gstin.dart';
import 'package:axial_billing/core/india/states.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('kIndianStates includes expected codes and names', () {
    expect(kIndianStates, hasLength(37));
    expect(kIndianStates['32'], 'Kerala');
    expect(kIndianStates['33'], 'Tamil Nadu');
    expect(kIndianStates['97'], 'Other Territory');
  });

  test('isValidGstin passes valid GSTIN matching selected state', () {
    expect(isValidGstin('32AAAAA0000A1Z5', '32'), isTrue);
    expect(isValidGstin('33AAAAA0000A1Z5', '33'), isTrue);
    expect(isValidGstin('32BBBBB1111B1Z6', '32'), isTrue);
  });

  test('isValidGstin rejects state mismatch', () {
    expect(isValidGstin('32AAAAA0000A1Z5', '33'), isFalse);
  });

  test('isValidGstin rejects wrong length, lowercase, and bad state', () {
    expect(isValidGstin('32AAAAA0000A1Z', '32'), isFalse);
    expect(isValidGstin('32aaaaa0000a1z5', '32'), isFalse);
    expect(isValidGstin('32AAAAA0000A1Z5 ', '32'), isFalse);
    expect(isValidGstin('99AAAAA0000A1Z5', '99'), isFalse);
    expect(isValidGstin('', '32'), isFalse);
  });

  test('normalizeGstin trims and upper-cases input', () {
    expect(normalizeGstin(' 32aaaaa0000a1z5 '), '32AAAAA0000A1Z5');
  });
}
