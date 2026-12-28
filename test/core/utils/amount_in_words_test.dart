import 'package:axial_billing/core/utils/amount_in_words.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('amountInWords matches all Indian numbering vectors and rejects out-of-range values', () {
    const Map<int, String> vectors = <int, String>{
      0: 'Rupees Zero Only',
      100: 'Rupees One Only',
      2100: 'Rupees Twenty One Only',
      10150: 'Rupees One Hundred One and Paise Fifty Only',
      123456: 'Rupees One Thousand Two Hundred Thirty Four and Paise Fifty Six Only',
      5: 'Paise Five Only',
      10000000: 'Rupees One Lakh Only',
      1000000000: 'Rupees One Crore Only',
      999999900: 'Rupees Ninety Nine Lakh Ninety Nine Thousand Nine Hundred Ninety Nine Only',
      123456789: 'Rupees Twelve Lakh Thirty Four Thousand Five Hundred Sixty Seven and Paise Eighty Nine Only',
      1000000000000: 'Rupees One Thousand Crore Only',
      1900: 'Rupees Nineteen Only',
      10100: 'Rupees One Hundred One Only',
      100000: 'Rupees One Thousand Only',
    };

    for (final MapEntry<int, String> e in vectors.entries) {
      expect(amountInWords(e.key), e.value, reason: 'Failed for ${e.key}');
    }

    expect(() => amountInWords(-1), throwsArgumentError);
    expect(() => amountInWords(1000000000001), throwsArgumentError);
  });
}
