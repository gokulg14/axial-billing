import 'dart:typed_data';

import '../../core/errors/app_exception.dart';
import '../settings_service.dart';

/// Maximum copies allowed per item in one label sheet request.
const int kMaxLabelCopiesPerItem = 500;

/// Maximum total labels permitted in one label sheet build.
const int kMaxTotalLabels = 5000;

/// Standard A4 portrait width in millimetres.
const double kA4WidthMm = 210.0;

/// Standard A4 portrait height in millimetres.
const double kA4HeightMm = 297.0;

/// Selection request for printing barcode labels for a single item.
class LabelRequest {
  const LabelRequest({
    required this.itemId,
    this.copies = 1,
    this.useMrp = false,
  });

  final int itemId;
  final int copies;
  final bool useMrp;
}

/// Physical grid dimensions for an A4 barcode sticker sheet.
class LabelLayout {
  const LabelLayout({
    required this.columns,
    required this.rows,
    required this.labelWidthMm,
    required this.labelHeightMm,
    required this.marginTopMm,
    required this.marginLeftMm,
    required this.gapXMm,
    required this.gapYMm,
    this.startPosition = 1,
  });

  final int columns;
  final int rows;
  final double labelWidthMm;
  final double labelHeightMm;
  final double marginTopMm;
  final double marginLeftMm;
  final double gapXMm;
  final double gapYMm;

  /// One-based starting slot on the first page (`1..columns*rows`).
  final int startPosition;

  /// Number of label slots per A4 page.
  int get labelsPerPage => columns * rows;

  /// Loads grid dimensions from [settings] with the given [startPosition].
  static Future<LabelLayout> fromSettings(
    SettingsService settings, {
    int startPosition = 1,
  }) async {
    final int cols = await settings.getInt('label_columns');
    final int rows = await settings.getInt('label_rows');
    final double w =
        double.tryParse(await settings.getString('label_width_mm')) ?? 70;
    final double h =
        double.tryParse(await settings.getString('label_height_mm')) ?? 37;
    final double mt =
        double.tryParse(await settings.getString('label_margin_top_mm')) ?? 4.5;
    final double ml =
        double.tryParse(await settings.getString('label_margin_left_mm')) ?? 0;
    final double gx =
        double.tryParse(await settings.getString('label_gap_x_mm')) ?? 0;
    final double gy =
        double.tryParse(await settings.getString('label_gap_y_mm')) ?? 0;
    return LabelLayout(
      columns: cols,
      rows: rows,
      labelWidthMm: w,
      labelHeightMm: h,
      marginTopMm: mt,
      marginLeftMm: ml,
      gapXMm: gx,
      gapYMm: gy,
      startPosition: startPosition,
    );
  }
}

/// Zero-based page, row, and column placement for one sticker label.
class LabelSlot {
  const LabelSlot({
    required this.page,
    required this.row,
    required this.column,
  });

  final int page;
  final int row;
  final int column;

  @override
  bool operator ==(Object other) =>
      other is LabelSlot &&
      other.page == page &&
      other.row == row &&
      other.column == column;

  @override
  int get hashCode => Object.hash(page, row, column);

  @override
  String toString() => 'LabelSlot(page: $page, row: $row, column: $column)';
}

/// Output of building a barcode label sheet PDF, including skipped unbarcoded items.
class LabelBuildResult {
  const LabelBuildResult({required this.bytes, required this.skippedItemNames});

  final Uint8List bytes;
  final List<String> skippedItemNames;
}

/// Validates [layout] ranges and verifies the grid fits on an A4 (`210 x 297 mm`) page.
void validateLabelLayout(LabelLayout layout) {
  if (layout.columns < 1 ||
      layout.columns > 10 ||
      layout.rows < 1 ||
      layout.rows > 20 ||
      layout.labelWidthMm < 20 ||
      layout.labelWidthMm > 210 ||
      layout.labelHeightMm < 10 ||
      layout.labelHeightMm > 297 ||
      layout.marginTopMm < 0 ||
      layout.marginTopMm > 50 ||
      layout.marginLeftMm < 0 ||
      layout.marginLeftMm > 50 ||
      layout.gapXMm < 0 ||
      layout.gapXMm > 50 ||
      layout.gapYMm < 0 ||
      layout.gapYMm > 50 ||
      layout.startPosition < 1 ||
      layout.startPosition > layout.labelsPerPage) {
    throw const AppException(
      'Label layout values are outside the allowed range.',
      key: 'errInvalidLabelSetting',
    );
  }

  final double totalW =
      layout.marginLeftMm +
      layout.columns * layout.labelWidthMm +
      (layout.columns - 1) * layout.gapXMm;
  final double totalH =
      layout.marginTopMm +
      layout.rows * layout.labelHeightMm +
      (layout.rows - 1) * layout.gapYMm;
  if (totalW > kA4WidthMm + 0.01 || totalH > kA4HeightMm + 0.01) {
    throw const AppException(
      'Label grid does not fit on an A4 page.',
      key: 'errLabelLayoutTooBig',
    );
  }
}

/// Computes zero-based `(page, row, column)` slots for [labelCount] stickers.
List<LabelSlot> labelSlots(LabelLayout layout, int labelCount) {
  validateLabelLayout(layout);
  if (labelCount < 0 || labelCount > kMaxTotalLabels) {
    throw const AppException(
      'Too many labels requested (maximum 5,000 per sheet print).',
      key: 'errTooManyLabels',
    );
  }
  if (labelCount == 0) {
    return const <LabelSlot>[];
  }
  final int perPage = layout.labelsPerPage;
  final int startOffset = layout.startPosition - 1;
  final int page0Capacity = perPage - startOffset;
  final List<LabelSlot> slots = <LabelSlot>[];

  for (int i = 0; i < labelCount; i++) {
    if (i < page0Capacity) {
      final int idx = startOffset + i;
      slots.add(
        LabelSlot(
          page: 0,
          row: idx ~/ layout.columns,
          column: idx % layout.columns,
        ),
      );
    } else {
      final int afterPage0 = i - page0Capacity;
      final int page = 1 + (afterPage0 ~/ perPage);
      final int idx = afterPage0 % perPage;
      slots.add(
        LabelSlot(
          page: page,
          row: idx ~/ layout.columns,
          column: idx % layout.columns,
        ),
      );
    }
  }
  return slots;
}
