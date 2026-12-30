import 'dart:typed_data';

import 'package:axial_billing/core/utils/csv_reader.dart';
import 'package:axial_billing/core/utils/csv_writer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('CsvReader handles BOM, quotes, doubled quotes, commas, and multiline fields', () {
    const String raw =
        '\uFEFF"key","english","malayalam","status","note"\r\n'
        'save,"Save","സേവ് ചെയ്യുക",approved,"Plain note"\r\n'
        'multi,"Line 1\n""Quoted"", text","വരി 1\n""ഉദ്ധരണം""",check,"Has, comma"\r\n';

    final List<List<String>> rows = const CsvReader().parse(raw);
    expect(rows.length, 3);
    expect(rows[0], <String>['key', 'english', 'malayalam', 'status', 'note']);
    expect(rows[1], <String>[
      'save',
      'Save',
      'സേവ് ചെയ്യുക',
      'approved',
      'Plain note',
    ]);
    expect(rows[2], <String>[
      'multi',
      'Line 1\n"Quoted", text',
      'വരി 1\n"ഉദ്ധരണം"',
      'check',
      'Has, comma',
    ]);
  });

  test('CsvReader round-trips CsvWriter output including UTF-8 BOM', () {
    final List<List<String>> source = <List<String>>[
      <String>['Header 1', 'Header, 2', 'Header "3"'],
      <String>['അരി 5 കിലോ', 'Line A\nLine B', ''],
      <String>['123.45', 'a""b', 'Kochi, Kerala'],
    ];
    final Uint8List bytes = const CsvWriter().toBytes(source);
    expect(bytes.sublist(0, 3), <int>[0xEF, 0xBB, 0xBF]);

    final List<List<String>> decoded = const CsvReader().parseBytes(bytes);
    expect(decoded, source);
  });

  test('CsvReader rejects unterminated quotes', () {
    expect(
      () => const CsvReader().parse('a,"unterminated'),
      throwsFormatException,
    );
  });
}
