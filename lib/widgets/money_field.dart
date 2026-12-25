import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/money.dart';

/// Desktop money input showing rupees (`0.00`), selecting all on focus and
/// formatting with Indian digit grouping on blur while emitting integer paise.
class MoneyField extends StatefulWidget {
  const MoneyField({
    required this.label,
    required this.onChanged,
    this.initialPaise,
    this.allowNegative = false,
    this.enabled = true,
    this.autofocus = false,
    this.errorText,
    this.helperText,
    this.textInputAction = TextInputAction.next,
    this.onSubmitted,
    this.focusNode,
    super.key,
  });

  final String label;
  final ValueChanged<int?> onChanged;
  final int? initialPaise;
  final bool allowNegative;
  final bool enabled;
  final bool autofocus;
  final String? errorText;
  final String? helperText;
  final TextInputAction textInputAction;
  final VoidCallback? onSubmitted;
  final FocusNode? focusNode;

  @override
  State<MoneyField> createState() => MoneyFieldState();
}

/// Public state exposing [setPaise] for programmatic updates such as generated values.
class MoneyFieldState extends State<MoneyField> {
  late final TextEditingController _controller;
  FocusNode? _ownedFocusNode;

  FocusNode get _effectiveFocus => widget.focusNode ?? _ownedFocusNode!;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.initialPaise != null
          ? formatRupees(widget.initialPaise!)
          : '',
    );
    if (widget.focusNode == null) {
      _ownedFocusNode = FocusNode();
    }
    _effectiveFocus.addListener(_onFocusChanged);
  }

  @override
  void didUpdateWidget(covariant MoneyField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      final FocusNode previousFocus = oldWidget.focusNode ?? _ownedFocusNode!;
      previousFocus.removeListener(_onFocusChanged);
      if (widget.focusNode == null && _ownedFocusNode == null) {
        _ownedFocusNode = FocusNode();
      }
      _effectiveFocus.addListener(_onFocusChanged);
    }
    if (oldWidget.initialPaise != widget.initialPaise &&
        !_effectiveFocus.hasFocus) {
      setPaise(widget.initialPaise);
    }
  }

  @override
  void dispose() {
    _effectiveFocus.removeListener(_onFocusChanged);
    _ownedFocusNode?.dispose();
    _controller.dispose();
    super.dispose();
  }

  /// Replaces the displayed text with [paise] (or clears when `null`).
  void setPaise(int? paise) {
    _controller.text = paise == null ? '' : formatRupees(paise);
  }

  void _onFocusChanged() {
    if (_effectiveFocus.hasFocus) {
      if (_controller.text.isNotEmpty) {
        _controller.selection = TextSelection(
          baseOffset: 0,
          extentOffset: _controller.text.length,
        );
      }
      return;
    }

    final int? paise = _parseSafe(_controller.text);
    if (paise != null) {
      final String formatted = formatRupees(paise);
      if (_controller.text != formatted) {
        _controller.text = formatted;
      }
    }
  }

  int? _parseSafe(String raw) {
    final String trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    try {
      final int paise = parseRupees(trimmed);
      if (!widget.allowNegative && paise < 0) {
        return null;
      }
      return paise;
    } on Exception {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      focusNode: _effectiveFocus,
      enabled: widget.enabled,
      autofocus: widget.autofocus,
      textAlign: TextAlign.right,
      style: AppTheme.amountTextStyle,
      textInputAction: widget.textInputAction,
      onSubmitted: (_) => widget.onSubmitted?.call(),
      onChanged: (String text) => widget.onChanged(_parseSafe(text)),
      decoration: InputDecoration(
        labelText: widget.label.isEmpty ? null : widget.label,
        isDense: widget.label.isEmpty,
        prefixText: '₹ ',
        errorText: widget.errorText,
        helperText: widget.helperText,
      ),
    );
  }
}
