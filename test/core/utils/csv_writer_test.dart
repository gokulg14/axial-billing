import 'dart:typed_data';

import 'package:axial_billing/core/utils/csv_writer.dart';
import 'package:axial_billing/core/utils/money.dart';
import 'package:axial_billing/core/utils/qty.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('CsvWriter escapes commas, quotes, and newlines per RFC 4180', () {
    expect(CsvWriter.escapeField('He said "hi", ok'), '"He said ""hi"", ok"');
    expect(CsvWriter.escapeField('plain'), 'plain');
    expect(CsvWriter.escapeField('line1\nline2'), '"line1\nline2"');
  });

  test(
    'CsvWriter prepends UTF-8 BOM and writes CRLF rows with plain numbers',
    () {
      const CsvWriter writer = CsvWriter();
      final Uint8List bytes = writer.toBytes(<List<String>>[
        <String>['Item', 'Qty', 'Total'],
        <String>['He said "hi", ok', qtyToPlain(1500), paiseToPlain(123456)],
      ]);

      expect(bytes.sublist(0, 3), <int>[0xEF, 0xBB, 0xBF]);

      final String text = writer.build(<List<String>>[
        <String>['Item', 'Qty', 'Total'],
        <String>['He said "hi", ok', qtyToPlain(1500), paiseToPlain(123456)],
      ]);
      expect(
        text,
        '\uFEFFItem,Qty,Total\r\n"He said ""hi"", ok",1.5,1234.56\r\n',
      );
    },
  );
}
