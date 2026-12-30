import 'dart:io';

import 'package:axial_billing/core/utils/translation_sheet.dart';

/// Imports reviewed Malayalam strings from `docs/TRANSLATION_REVIEW.csv` into `app_ml.arb`.
void main(List<String> args) {
  final String inputPath = args.isNotEmpty
      ? args.first
      : 'docs/TRANSLATION_REVIEW.csv';
  try {
    final int count = importTranslationSheet(csvInputPath: inputPath);
    // CLI tool progress line (allowed outside lib/).
    // ignore: avoid_print
    print(
      'Imported $count Malayalam translations into lib/core/l10n/app_ml.arb',
    );
  } on FormatException catch (e) {
    stderr.writeln('Import rejected: ${e.message}');
    exitCode = 1;
  }
}
