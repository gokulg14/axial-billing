import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/l10n/app_localizations.dart';
import '../services/tax_models.dart';
import 'invoice_lines_row.dart';

/// Display and editing model for a row in [InvoiceLinesGrid].
class GridLine {
  const GridLine({
    required this.itemId,
    required this.name,
    required this.hsn,
    required this.unit,
    required this.qtyMilli,
    required this.rate,
    required this.discountValue,
    required this.taxPercentX100,
    this.lineTotal,
    this.warning,
  });

  final int itemId;
  final String name;
  final String hsn;
  final String unit;
  final int qtyMilli;
  final int rate;
  final int discountValue;
  final int taxPercentX100;
  final int? lineTotal;
  final String? warning;
}

/// Reusable invoice lines grid for Sales (M5) and Purchases (M6).
class InvoiceLinesGrid extends StatefulWidget {
  const InvoiceLinesGrid({
    required this.lines,
    required this.discountMode,
    required this.showDiscount,
    required this.rateLabel,
    required this.onQtyChanged,
    required this.onRateChanged,
    required this.onDiscountChanged,
    required this.onRemove,
    super.key,
  });

  final List<GridLine> lines;
  final DiscountMode discountMode;
  final bool showDiscount;
  final String rateLabel;
  final void Function(int index, int milli) onQtyChanged;
  final void Function(int index, int paise) onRateChanged;
  final void Function(int index, int value) onDiscountChanged;
  final void Function(int index) onRemove;

  @override
  State<InvoiceLinesGrid> createState() => _InvoiceLinesGridState();
}

class _InvoiceLinesGridState extends State<InvoiceLinesGrid> {
  final FocusNode _gridFocus = FocusNode();
  final List<FocusNode> _qtyNodes = <FocusNode>[];
  int? _selectedIndex;
  int _activeCellCount = 0;

  @override
  void initState() {
    super.initState();
    _syncQtyNodes();
  }

  @override
  void didUpdateWidget(covariant InvoiceLinesGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncQtyNodes();
    if (_selectedIndex != null && _selectedIndex! >= widget.lines.length) {
      _selectedIndex = widget.lines.isEmpty ? null : widget.lines.length - 1;
    }
  }

  void _syncQtyNodes() {
    while (_qtyNodes.length < widget.lines.length) {
      _qtyNodes.add(FocusNode());
    }
    while (_qtyNodes.length > widget.lines.length) {
      _qtyNodes.removeLast().dispose();
    }
  }

  @override
  void dispose() {
    _gridFocus.dispose();
    for (final FocusNode node in _qtyNodes) {
      node.dispose();
    }
    super.dispose();
  }

  KeyEventResult _onGridKey(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.delete &&
        _activeCellCount == 0 &&
        _selectedIndex != null &&
        _selectedIndex! >= 0 &&
        _selectedIndex! < widget.lines.length) {
      widget.onRemove(_selectedIndex!);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final double minTableWidth = widget.showDiscount ? 760 : 650;

    return Focus(
      focusNode: _gridFocus,
      onKeyEvent: _onGridKey,
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: colors.outlineVariant),
          borderRadius: BorderRadius.circular(8),
        ),
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double tableWidth = math.max(
              constraints.maxWidth,
              minTableWidth,
            );
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: tableWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _buildHeader(context, l10n, colors),
                    const Divider(height: 1),
                    Expanded(
                      child: widget.lines.isEmpty
                          ? Center(child: Text(l10n.salesNoLinesHint))
                          : FocusTraversalGroup(
                              policy: OrderedTraversalPolicy(),
                              child: ListView.builder(
                                itemCount: widget.lines.length,
                                itemBuilder: (BuildContext context, int i) {
                                  final FocusNode? nextQty =
                                      i + 1 < _qtyNodes.length
                                      ? _qtyNodes[i + 1]
                                      : null;
                                  return InvoiceLineRowWidget(
                                    key: ValueKey<String>(
                                      'row_${widget.lines[i].itemId}_$i',
                                    ),
                                    index: i,
                                    line: widget.lines[i],
                                    discountMode: widget.discountMode,
                                    showDiscount: widget.showDiscount,
                                    selected: _selectedIndex == i,
                                    qtyFocus: _qtyNodes[i],
                                    nextRowQtyFocus: nextQty,
                                    onSelect: () => setState(() {
                                      _selectedIndex = i;
                                    }),
                                    onTapRow: () {
                                      setState(() => _selectedIndex = i);
                                      _gridFocus.requestFocus();
                                    },
                                    onCellFocusChanged: (bool hasFocus) {
                                      _activeCellCount = math.max(
                                        0,
                                        _activeCellCount + (hasFocus ? 1 : -1),
                                      );
                                    },
                                    onQtyCommitted: (int milli) =>
                                        widget.onQtyChanged(i, milli),
                                    onRateCommitted: (int paise) =>
                                        widget.onRateChanged(i, paise),
                                    onDiscountCommitted: (int val) =>
                                        widget.onDiscountChanged(i, val),
                                    onRemove: () => widget.onRemove(i),
                                  );
                                },
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    AppLocalizations l10n,
    ColorScheme colors,
  ) {
    final TextStyle style =
        (Theme.of(context).textTheme.bodySmall ?? const TextStyle(fontSize: 13))
            .copyWith(fontWeight: FontWeight.w600);
    return Container(
      color: colors.surfaceContainerHighest.withValues(alpha: 0.5),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        children: <Widget>[
          SizedBox(width: 32, child: Text(l10n.salesGridNo, style: style)),
          Expanded(flex: 3, child: Text(l10n.salesGridItem, style: style)),
          const SizedBox(width: 6),
          SizedBox(width: 64, child: Text(l10n.salesGridHsn, style: style)),
          const SizedBox(width: 6),
          SizedBox(
            width: 84,
            child: Text(
              l10n.salesGridQty,
              textAlign: TextAlign.right,
              style: style,
            ),
          ),
          const SizedBox(width: 6),
          SizedBox(width: 44, child: Text(l10n.salesGridUnit, style: style)),
          const SizedBox(width: 6),
          SizedBox(
            width: 112,
            child: Text(
              widget.rateLabel,
              textAlign: TextAlign.right,
              style: style,
            ),
          ),
          if (widget.showDiscount) ...<Widget>[
            const SizedBox(width: 6),
            SizedBox(
              width: 100,
              child: Text(
                l10n.salesGridDiscount,
                textAlign: TextAlign.right,
                style: style,
              ),
            ),
          ],
          const SizedBox(width: 6),
          SizedBox(
            width: 56,
            child: Text(
              l10n.salesGridTax,
              textAlign: TextAlign.right,
              style: style,
            ),
          ),
          const SizedBox(width: 6),
          SizedBox(
            width: 108,
            child: Text(
              l10n.salesGridAmount,
              textAlign: TextAlign.right,
              style: style,
            ),
          ),
          const SizedBox(width: 44),
        ],
      ),
    );
  }
}
