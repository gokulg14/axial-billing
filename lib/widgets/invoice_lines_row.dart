import 'package:flutter/material.dart';

import '../core/l10n/app_localizations.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/money.dart';
import '../services/tax_models.dart';
import '../services/tax_rate_service.dart';
import 'invoice_lines_cells.dart';
import 'invoice_lines_grid.dart';
import 'money_field.dart';
import 'percent_field.dart';
import 'qty_field.dart';

/// Single editable row in [InvoiceLinesGrid]. Commits on Enter, Tab, or blur.
class InvoiceLineRowWidget extends StatefulWidget {
  const InvoiceLineRowWidget({
    required this.index,
    required this.line,
    required this.discountMode,
    required this.showDiscount,
    required this.selected,
    required this.qtyFocus,
    required this.nextRowQtyFocus,
    required this.onSelect,
    required this.onTapRow,
    required this.onCellFocusChanged,
    required this.onQtyCommitted,
    required this.onRateCommitted,
    required this.onDiscountCommitted,
    required this.onRemove,
    super.key,
  });

  final int index;
  final GridLine line;
  final DiscountMode discountMode;
  final bool showDiscount;
  final bool selected;
  final FocusNode qtyFocus;
  final FocusNode? nextRowQtyFocus;
  final VoidCallback onSelect;
  final VoidCallback onTapRow;
  final ValueChanged<bool> onCellFocusChanged;
  final ValueChanged<int> onQtyCommitted;
  final ValueChanged<int> onRateCommitted;
  final ValueChanged<int> onDiscountCommitted;
  final VoidCallback onRemove;

  @override
  State<InvoiceLineRowWidget> createState() => _InvoiceLineRowWidgetState();
}

class _InvoiceLineRowWidgetState extends State<InvoiceLineRowWidget> {
  final FocusNode _rateFocus = FocusNode();
  final FocusNode _discFocus = FocusNode();
  final GlobalKey<QtyFieldState> _qtyKey = GlobalKey<QtyFieldState>();
  final GlobalKey<MoneyFieldState> _rateKey = GlobalKey<MoneyFieldState>();
  final GlobalKey<MoneyFieldState> _discAmtKey = GlobalKey<MoneyFieldState>();
  final GlobalKey<PercentFieldState> _discPctKey =
      GlobalKey<PercentFieldState>();

  int? _pendingQty;
  int? _pendingRate;
  int? _pendingDiscount;
  bool _qtyDirty = false;
  bool _rateDirty = false;
  bool _discDirty = false;

  @override
  void initState() {
    super.initState();
    widget.qtyFocus.addListener(_onQtyFocus);
    _rateFocus.addListener(_onRateFocus);
    _discFocus.addListener(_onDiscFocus);
  }

  @override
  void didUpdateWidget(covariant InvoiceLineRowWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.qtyFocus != widget.qtyFocus) {
      oldWidget.qtyFocus.removeListener(_onQtyFocus);
      widget.qtyFocus.addListener(_onQtyFocus);
    }
  }

  @override
  void dispose() {
    widget.qtyFocus.removeListener(_onQtyFocus);
    _rateFocus.removeListener(_onRateFocus);
    _discFocus.removeListener(_onDiscFocus);
    _rateFocus.dispose();
    _discFocus.dispose();
    super.dispose();
  }

  void _onQtyFocus() => _handleFocus(widget.qtyFocus.hasFocus, _commitQty);
  void _onRateFocus() => _handleFocus(_rateFocus.hasFocus, _commitRate);
  void _onDiscFocus() => _handleFocus(_discFocus.hasFocus, _commitDiscount);

  void _handleFocus(bool hasFocus, VoidCallback commit) {
    widget.onCellFocusChanged(hasFocus);
    if (hasFocus) {
      widget.onSelect();
    } else {
      commit();
    }
  }

  void _commitQty() {
    if (!_qtyDirty) return;
    _qtyDirty = false;
    final int? val = _pendingQty;
    if (val != null) {
      widget.onQtyCommitted(val);
    } else {
      _qtyKey.currentState?.setMilli(widget.line.qtyMilli);
    }
  }

  void _commitRate() {
    if (!_rateDirty) return;
    _rateDirty = false;
    final int? val = _pendingRate;
    if (val != null) {
      widget.onRateCommitted(val);
    } else {
      _rateKey.currentState?.setPaise(widget.line.rate);
    }
  }

  void _commitDiscount() {
    if (!_discDirty) return;
    _discDirty = false;
    final int? val = _pendingDiscount;
    if (val != null) {
      widget.onDiscountCommitted(val);
    } else if (widget.discountMode == DiscountMode.percent) {
      _discPctKey.currentState?.setPercentX100(widget.line.discountValue);
    } else {
      _discAmtKey.currentState?.setPaise(widget.line.discountValue);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextStyle style =
        Theme.of(context).textTheme.bodySmall ?? const TextStyle(fontSize: 13);
    final TextStyle numStyle = style.copyWith(
      fontFeatures: AppTheme.amountTextStyle.fontFeatures,
    );
    final String? warning = widget.line.warning;
    final double base = (widget.index * 3).toDouble();

    return InkWell(
      onTap: widget.onTapRow,
      child: Container(
        decoration: BoxDecoration(
          color: widget.selected
              ? colors.primaryContainer.withValues(alpha: 0.25)
              : null,
          border: Border(
            bottom: BorderSide(color: colors.outlineVariant, width: 0.5),
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                SizedBox(
                  width: 32,
                  child: Text('${widget.index + 1}', style: style),
                ),
                Expanded(
                  flex: 3,
                  child: GridTextCell(widget.line.name, style: style),
                ),
                const SizedBox(width: 6),
                SizedBox(
                  width: 64,
                  child: GridTextCell(widget.line.hsn, style: style),
                ),
                const SizedBox(width: 6),
                SizedBox(
                  width: 84,
                  child: FocusTraversalOrder(
                    order: NumericFocusOrder(base),
                    child: QtyField(
                      key: _qtyKey,
                      label: '',
                      focusNode: widget.qtyFocus,
                      initialMilli: widget.line.qtyMilli,
                      onChanged: (int? v) {
                        _pendingQty = v;
                        _qtyDirty = true;
                      },
                      onSubmitted: () {
                        _commitQty();
                        _rateFocus.requestFocus();
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                SizedBox(
                  width: 44,
                  child: GridTextCell(widget.line.unit, style: style),
                ),
                const SizedBox(width: 6),
                SizedBox(
                  width: 112,
                  child: FocusTraversalOrder(
                    order: NumericFocusOrder(base + 1),
                    child: MoneyField(
                      key: _rateKey,
                      label: '',
                      focusNode: _rateFocus,
                      initialPaise: widget.line.rate,
                      onChanged: (int? v) {
                        _pendingRate = v;
                        _rateDirty = true;
                      },
                      onSubmitted: () {
                        _commitRate();
                        if (widget.showDiscount) {
                          _discFocus.requestFocus();
                        } else {
                          widget.nextRowQtyFocus?.requestFocus();
                        }
                      },
                    ),
                  ),
                ),
                if (widget.showDiscount) ...<Widget>[
                  const SizedBox(width: 6),
                  SizedBox(
                    width: 100,
                    child: FocusTraversalOrder(
                      order: NumericFocusOrder(base + 2),
                      child: buildGridDiscountField(
                        discountMode: widget.discountMode,
                        pctKey: _discPctKey,
                        amtKey: _discAmtKey,
                        focusNode: _discFocus,
                        initialValue: widget.line.discountValue,
                        onChanged: (int? v) {
                          _pendingDiscount = v;
                          _discDirty = true;
                        },
                        onSubmitted: () {
                          _commitDiscount();
                          widget.nextRowQtyFocus?.requestFocus();
                        },
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: 6),
                SizedBox(
                  width: 56,
                  child: Text(
                    formatTaxPercent(widget.line.taxPercentX100),
                    textAlign: TextAlign.right,
                    style: numStyle,
                  ),
                ),
                const SizedBox(width: 6),
                SizedBox(
                  width: 108,
                  child: Text(
                    widget.line.lineTotal != null
                        ? formatRupees(widget.line.lineTotal!)
                        : '—',
                    textAlign: TextAlign.right,
                    style: numStyle.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(width: 4),
                Focus(
                  canRequestFocus: false,
                  skipTraversal: true,
                  child: IconButton(
                    icon: const Icon(Icons.delete_outline, size: 18),
                    tooltip: l10n.salesRemoveLineTooltip,
                    onPressed: widget.onRemove,
                  ),
                ),
              ],
            ),
            if (warning != null && warning.isNotEmpty)
              GridRowWarningBanner(message: warning, textStyle: style),
          ],
        ),
      ),
    );
  }
}
