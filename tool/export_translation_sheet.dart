import 'package:axial_billing/core/utils/translation_sheet.dart';

/// Exports English and Malayalam ARB keys to `docs/TRANSLATION_REVIEW.csv`.
void main(List<String> args) {
  final String outputPath = args.isNotEmpty
      ? args.first
      : 'docs/TRANSLATION_REVIEW.csv';
  final int count = exportTranslationSheet(csvOutputPath: outputPath);
  // CLI tool progress line (allowed outside lib/).
  // ignore: avoid_print
  print('Exported $count translation keys to $outputPath');
}
