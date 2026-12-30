import 'dart:convert';
import 'dart:io';

import 'package:axial_billing/core/utils/csv_reader.dart';
import 'package:axial_billing/core/utils/translation_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  test('exportTranslationSheet and importTranslationSheet round-trip with metadata preserved and validation enforced', () {
    final Directory dir = Directory.systemTemp.createTempSync('axial_t_sheet_');
    addTearDown(() {
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    });

    final String enPath = p.join(dir.path, 'app_en.arb');
    final String mlPath = p.join(dir.path, 'app_ml.arb');
    final String csvPath = p.join(dir.path, 'TRANSLATION_REVIEW.csv');

    File(enPath).writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert(<String, Object?>{
        '@@locale': 'en',
        'save': 'Save',
        'greet': 'Hello {name} in {city}',
        '@greet': <String, Object?>{
          'placeholders': <String, Object?>{
            'name': <String, String>{'type': 'String'},
            'city': <String, String>{'type': 'String'},
          },
        },
        'ownerRebuildStockConfirm': 'Rebuild stock totals now?',
      }),
    );
    File(mlPath).writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert(<String, Object?>{
        '@@locale': 'ml',
        'save': 'സേവ് ചെയ്യുക',
        'greet': 'നമസ്കാരം {name} ({city})',
        '@greet': <String, Object?>{
          'placeholders': <String, Object?>{
            'name': <String, String>{'type': 'String'},
            'city': <String, String>{'type': 'String'},
          },
        },
        'ownerRebuildStockConfirm': 'സ്റ്റോക്ക് ആകെ പുതുക്കണോ?',
      }),
    );

    final int exported = exportTranslationSheet(
      enArbPath: enPath,
      mlArbPath: mlPath,
      csvOutputPath: csvPath,
    );
    expect(exported, 3);
    final List<List<String>> rows = const CsvReader().parseBytes(
      File(csvPath).readAsBytesSync(),
    );
    expect(rows[0], <String>['key', 'english', 'malayalam', 'status', 'note']);
    expect(rows[1][3], 'draft');
    expect(rows[3][3], 'check');

    // Import succeeds and keeps @greet metadata.
    final int imported = importTranslationSheet(
      enArbPath: enPath,
      mlArbPath: mlPath,
      csvInputPath: csvPath,
    );
    expect(imported, 3);
    final Map<String, Object?> mlJson =
        jsonDecode(File(mlPath).readAsStringSync()) as Map<String, Object?>;
    expect(mlJson['@@locale'], 'ml');
    expect(mlJson['@greet'], isA<Map<String, Object?>>());

    // Reject missing placeholder.
    final String badPlaceholdersCsv = p.join(dir.path, 'bad_placeholders.csv');
    File(badPlaceholdersCsv).writeAsStringSync(
      'key,english,malayalam,status,note\r\n'
      'greet,"Hello {name} in {city}","നമസ്കാരം {name}",draft,\r\n',
    );
    expect(
      () => importTranslationSheet(
        enArbPath: enPath,
        mlArbPath: mlPath,
        csvInputPath: badPlaceholdersCsv,
      ),
      throwsFormatException,
    );

    // Reject empty Malayalam value.
    final String emptyMlCsv = p.join(dir.path, 'empty_ml.csv');
    File(emptyMlCsv).writeAsStringSync(
      'key,english,malayalam,status,note\r\n'
      'save,"Save","   ",draft,\r\n',
    );
    expect(
      () => importTranslationSheet(
        enArbPath: enPath,
        mlArbPath: mlPath,
        csvInputPath: emptyMlCsv,
      ),
      throwsFormatException,
    );
  });
}
