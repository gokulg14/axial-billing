import 'package:flutter/services.dart';
import 'package:pdf/widgets.dart' as pw;

/// Bundled PDF font theme supporting Latin and Malayalam glyphs offline.
class PdfFonts {
  const PdfFonts._();

  static const String regularPath = 'assets/fonts/NotoSans-Regular.ttf';
  static const String boldPath = 'assets/fonts/NotoSans-Bold.ttf';
  static const String malayalamRegularPath =
      'assets/fonts/NotoSansMalayalam-Regular.ttf';
  static const String malayalamBoldPath =
      'assets/fonts/NotoSansMalayalam-Bold.ttf';

  /// Loads bundled Noto Sans + Noto Sans Malayalam TTFs via [loader] (defaults to `rootBundle.load`).
  static Future<pw.ThemeData> theme({
    Future<ByteData> Function(String path)? loader,
  }) async {
    final Future<ByteData> Function(String) load = loader ?? rootBundle.load;
    final ByteData regularData = await load(regularPath);
    final ByteData boldData = await load(boldPath);
    final ByteData mlRegularData = await load(malayalamRegularPath);
    final ByteData mlBoldData = await load(malayalamBoldPath);

    final pw.Font base = pw.Font.ttf(regularData);
    final pw.Font bold = pw.Font.ttf(boldData);
    final pw.Font mlRegular = pw.Font.ttf(mlRegularData);
    final pw.Font mlBold = pw.Font.ttf(mlBoldData);

    return pw.ThemeData.withFont(
      base: base,
      bold: bold,
      fontFallback: <pw.Font>[mlRegular, mlBold],
    );
  }
}
