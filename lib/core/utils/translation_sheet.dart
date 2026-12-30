import 'dart:convert';
import 'dart:io';

import 'csv_reader.dart';
import 'csv_writer.dart';

/// Allowed status values in `docs/TRANSLATION_REVIEW.csv`.
const Set<String> kValidTranslationStatuses = <String>{
  'draft',
  'check',
  'approved',
};

/// Domain-sensitive ARB keys flagged `check` for human Malayalam review.
const Set<String> kReviewCheckArbKeys = <String>{
  'setupSubtitle',
  'taxRatesInclusiveNote',
  'salesClockWarningConfirm',
  'salesClockWarningBlocked',
  'salesDiscountAmountLabel',
  'salesTaxableCol',
  'purchasesUpdateCostToggle',
  'reportGstTitle',
  'reportHsnTitle',
  'backupUnencryptedNote',
  'backupRestoreWarning',
  'backupRestartNote',
  'ownerRemoveDemoConfirm',
  'ownerRebuildStockConfirm',
  'errClockWrong',
  'errEditStockSold',
  'errCancelStockSold',
  'errNoBarcodeItems',
  'errLabelLayoutTooBig',
};

final RegExp _placeholderPattern = RegExp(r'\{[a-zA-Z0-9_]+\}');

/// Extracts sorted placeholder tokens (e.g. `{name}`) from [text].
List<String> extractArbPlaceholders(String text) {
  final List<String> tokens = _placeholderPattern
      .allMatches(text)
      .map((Match m) => m.group(0)!)
      .toList();
  tokens.sort();
  return tokens;
}

/// Returns `true` when [a] and [b] contain the exact same placeholder tokens.
bool sameArbPlaceholders(String a, String b) {
  final List<String> pa = extractArbPlaceholders(a);
  final List<String> pb = extractArbPlaceholders(b);
  if (pa.length != pb.length) {
    return false;
  }
  for (int i = 0; i < pa.length; i++) {
    if (pa[i] != pb[i]) {
      return false;
    }
  }
  return true;
}

/// Exports [enArbPath] and [mlArbPath] into [csvOutputPath] as UTF-8 BOM CSV.
///
/// Returns the number of exported translation keys.
int exportTranslationSheet({
  String enArbPath = 'lib/core/l10n/app_en.arb',
  String mlArbPath = 'lib/core/l10n/app_ml.arb',
  String csvOutputPath = 'docs/TRANSLATION_REVIEW.csv',
  Set<String> checkKeys = kReviewCheckArbKeys,
}) {
  final Map<String, Object?> enMap =
      jsonDecode(File(enArbPath).readAsStringSync()) as Map<String, Object?>;
  final Map<String, Object?> mlMap =
      jsonDecode(File(mlArbPath).readAsStringSync()) as Map<String, Object?>;

  final Map<String, (String status, String note)> existingMeta =
      _readExistingReviewMeta(csvOutputPath);

  final List<List<String>> rows = <List<String>>[
    <String>['key', 'english', 'malayalam', 'status', 'note'],
  ];

  int count = 0;
  for (final MapEntry<String, Object?> entry in enMap.entries) {
    final String key = entry.key;
    if (key.startsWith('@')) {
      continue;
    }
    final String english = '${entry.value ?? ''}';
    final String malayalam = '${mlMap[key] ?? ''}';
    final (String prevStatus, String prevNote)? prev = existingMeta[key];
    final String status = prev != null && prev.$1.isNotEmpty
        ? prev.$1
        : (checkKeys.contains(key) ? 'check' : 'draft');
    final String note = prev?.$2 ?? '';
    rows.add(<String>[key, english, malayalam, status, note]);
    count++;
  }

  final File outFile = File(csvOutputPath);
  outFile.parent.createSync(recursive: true);
  outFile.writeAsBytesSync(const CsvWriter().toBytes(rows));
  return count;
}

/// Imports reviewed Malayalam strings from [csvInputPath] back into [mlArbPath].
///
/// Validates non-empty Malayalam text and placeholder parity against [enArbPath],
/// preserving all `@key` metadata entries. Returns the number of imported keys.
int importTranslationSheet({
  String enArbPath = 'lib/core/l10n/app_en.arb',
  String mlArbPath = 'lib/core/l10n/app_ml.arb',
  String csvInputPath = 'docs/TRANSLATION_REVIEW.csv',
}) {
  final Map<String, Object?> enMap =
      jsonDecode(File(enArbPath).readAsStringSync()) as Map<String, Object?>;
  final Map<String, Object?> currentMlMap = File(mlArbPath).existsSync()
      ? jsonDecode(File(mlArbPath).readAsStringSync()) as Map<String, Object?>
      : Map<String, Object?>.of(enMap);

  final List<List<String>> rows = const CsvReader().parseBytes(
    File(csvInputPath).readAsBytesSync(),
  );
  if (rows.isEmpty) {
    throw const FormatException('Translation CSV is empty.');
  }
  final List<String> header = rows.first;
  const List<String> expectedHeader = <String>[
    'key',
    'english',
    'malayalam',
    'status',
    'note',
  ];
  if (header.length < 3 ||
      header[0] != expectedHeader[0] ||
      header[1] != expectedHeader[1] ||
      header[2] != expectedHeader[2]) {
    throw FormatException('Unexpected CSV header: $header');
  }

  final Map<String, String> imported = <String, String>{};
  for (int i = 1; i < rows.length; i++) {
    final List<String> row = rows[i];
    if (row.length < 3) {
      throw FormatException('Malformed CSV row at line ${i + 1}');
    }
    final String key = row[0].trim();
    if (key.isEmpty || key.startsWith('@')) {
      throw FormatException('Invalid translation key "$key" at line ${i + 1}');
    }
    if (!enMap.containsKey(key)) {
      throw FormatException('Unknown ARB key "$key" at line ${i + 1}');
    }
    final String english = '${enMap[key] ?? ''}';
    final String malayalam = row[2];
    if (malayalam.trim().isEmpty) {
      throw FormatException('Empty Malayalam translation for key "$key"');
    }
    if (!sameArbPlaceholders(english, malayalam)) {
      throw FormatException(
        'Placeholder mismatch for key "$key": '
        'expected ${extractArbPlaceholders(english)}, '
        'got ${extractArbPlaceholders(malayalam)}',
      );
    }
    imported[key] = malayalam;
  }

  final Map<String, Object?> updated = <String, Object?>{'@@locale': 'ml'};
  for (final MapEntry<String, Object?> entry in enMap.entries) {
    final String key = entry.key;
    if (key == '@@locale') {
      continue;
    }
    if (key.startsWith('@')) {
      updated[key] = currentMlMap[key] ?? entry.value;
    } else {
      updated[key] = imported[key] ?? currentMlMap[key] ?? entry.value;
    }
  }

  final String formatted = const JsonEncoder.withIndent('  ').convert(updated);
  File(mlArbPath).writeAsStringSync('$formatted\n');
  return imported.length;
}

Map<String, (String status, String note)> _readExistingReviewMeta(
  String csvPath,
) {
  final File file = File(csvPath);
  if (!file.existsSync()) {
    return <String, (String, String)>{};
  }
  final List<List<String>> rows = const CsvReader().parseBytes(
    file.readAsBytesSync(),
  );
  final Map<String, (String, String)> result = <String, (String, String)>{};
  for (int i = 1; i < rows.length; i++) {
    final List<String> row = rows[i];
    if (row.isEmpty) continue;
    final String key = row[0].trim();
    if (key.isEmpty) continue;
    final String status = row.length > 3 ? row[3].trim() : '';
    final String note = row.length > 4 ? row[4] : '';
    result[key] = (status, note);
  }
  return result;
}
