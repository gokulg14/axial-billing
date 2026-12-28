import 'package:axial_billing/core/pdf/print_strings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('PrintStrings has identical non-empty keys for en and ml', () {
    final PrintStrings en = PrintStrings.forLanguage('en');
    final PrintStrings ml = PrintStrings.forLanguage('ml');

    expect(en.keys.toSet(), ml.keys.toSet());
    for (final String key in en.keys) {
      expect(en[key], isNotEmpty, reason: 'Missing en value for $key');
      expect(ml[key], isNotEmpty, reason: 'Missing ml value for $key');
    }
    expect(en['taxInvoice'], 'TAX INVOICE');
    expect(en['cancelled'], 'CANCELLED');
  });
}
