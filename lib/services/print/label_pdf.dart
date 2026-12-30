import 'dart:math' as math;
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/errors/app_exception.dart';
import '../../core/utils/money.dart';
import '../../data/database.dart';
import 'label_models.dart';

/// Input item joined with its copy count and price selection for [buildLabelSheetPdf].
typedef ResolvedLabelItem = ({ItemRow item, int copies, bool useMrp});

/// Renders a multi-page A4 barcode sticker sheet PDF from [entries] and [layout].
Future<LabelBuildResult> buildLabelSheetPdf({
  required List<ResolvedLabelItem> entries,
  required LabelLayout layout,
  required pw.ThemeData theme,
}) async {
  validateLabelLayout(layout);

  final List<String> skipped = <String>[];
  final List<({String name, String barcode, int pricePaise})> stickers =
      <({String name, String barcode, int pricePaise})>[];

  for (final ResolvedLabelItem entry in entries) {
    if (entry.copies < 1 || entry.copies > kMaxLabelCopiesPerItem) {
      throw const AppException(
        'Label layout values are outside the allowed range.',
        key: 'errInvalidLabelSetting',
      );
    }
    final String code = entry.item.barcode.trim();
    if (code.isEmpty) {
      skipped.add(entry.item.name);
      continue;
    }
    final int price = entry.useMrp ? entry.item.mrp : entry.item.sellingPrice;
    final String displayName = _truncateName(entry.item.name);
    for (int c = 0; c < entry.copies; c++) {
      if (stickers.length >= kMaxTotalLabels) {
        throw const AppException(
          'Too many labels requested (maximum 5,000 per sheet print).',
          key: 'errTooManyLabels',
        );
      }
      stickers.add((name: displayName, barcode: code, pricePaise: price));
    }
  }

  if (stickers.isEmpty) {
    throw const AppException(
      'None of the selected items have a barcode.',
      key: 'errNoBarcodeItems',
    );
  }

  final List<LabelSlot> slots = labelSlots(layout, stickers.length);
  final int pageCount = slots.last.page + 1;
  final Map<int, List<int>> pageIndices = <int, List<int>>{};
  for (int i = 0; i < slots.length; i++) {
    pageIndices.putIfAbsent(slots[i].page, () => <int>[]).add(i);
  }

  final pw.Document doc = pw.Document(theme: theme);
  const double mm = PdfPageFormat.mm;
  final double cellW = layout.labelWidthMm * mm;
  final double cellH = layout.labelHeightMm * mm;
  final double barcodeH = math.max(14.0, math.min(34.0, cellH - 38.0));

  for (int p = 0; p < pageCount; p++) {
    final List<int> indices = pageIndices[p] ?? const <int>[];
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.zero,
        theme: theme,
        build: (pw.Context _) => pw.Stack(
          children: <pw.Widget>[
            for (final int idx in indices)
              pw.Positioned(
                left:
                    (layout.marginLeftMm +
                        slots[idx].column *
                            (layout.labelWidthMm + layout.gapXMm)) *
                    mm,
                top:
                    (layout.marginTopMm +
                        slots[idx].row *
                            (layout.labelHeightMm + layout.gapYMm)) *
                    mm,
                child: pw.Container(
                  width: cellW,
                  height: cellH,
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 4,
                  ),
                  child: pw.Column(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    children: <pw.Widget>[
                      pw.Text(
                        stickers[idx].name,
                        maxLines: 2,
                        textAlign: pw.TextAlign.center,
                        style: const pw.TextStyle(fontSize: 8),
                      ),
                      pw.BarcodeWidget(
                        barcode: pw.Barcode.code128(),
                        data: stickers[idx].barcode,
                        height: barcodeH,
                        drawText: false,
                      ),
                      pw.Text(
                        stickers[idx].barcode,
                        maxLines: 1,
                        style: const pw.TextStyle(fontSize: 7),
                      ),
                      pw.Text(
                        'Rs. ${formatRupees(stickers[idx].pricePaise)}',
                        style: const pw.TextStyle(
                          fontSize: 8.5,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  final Uint8List bytes = await doc.save();
  return LabelBuildResult(bytes: bytes, skippedItemNames: skipped);
}

String _truncateName(String name) {
  final String trimmed = name.trim();
  if (trimmed.length <= 42) {
    return trimmed;
  }
  return '${trimmed.substring(0, 39)}...';
}
