import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/qty.dart';

/// Desktop quantity input accepting up to 3 decimals and emitting thousandths (`milli`).
class QtyField extends StatefulWidget {
  const QtyField({
    required this.label,
    required this.onChanged,
    this.initialMilli,
    this.allowNegative = false,
    this.enabled = true,
    this.autofocus = false,
    this.errorText,
    this.helperText,
    this.suffixText,
    this.textInputAction = TextInputAction.next,
    this.onSubmitted,
    this.focusNode,
    super.key,
  });

  final String label;
  final ValueChanged<int?> onChanged;
  final int? initialMilli;
  final bool allowNegative;
  final bool enabled;
  final bool autofocus;
  final String? errorText;
  final String? helperText;
  final String? suffixText;
  final TextInputAction textInputAction;
  final VoidCallback? onSubmitted;
  final FocusNode? focusNode;

  @override
  State<QtyField> createState() => QtyFieldState();
}

/// Public state exposing [setMilli] for programmatic resets.
class QtyFieldState extends State<QtyField> {
  late final TextEditingController _controller;
  FocusNode? _ownedFocusNode;

  FocusNode get _effectiveFocus => widget.focusNode ?? _ownedFocusNode!;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.initialMilli != null ? formatQty(widget.initialMilli!) : '',
    );
    if (widget.focusNode == null) {
      _ownedFocusNode = FocusNode();
    }
    _effectiveFocus.addListener(_onFocusChanged);
  }

  @override
  void didUpdateWidget(covariant QtyField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      final FocusNode previousFocus = oldWidget.focusNode ?? _ownedFocusNode!;
      previousFocus.removeListener(_onFocusChanged);
      if (widget.focusNode == null && _ownedFocusNode == null) {
        _ownedFocusNode = FocusNode();
      }
      _effectiveFocus.addListener(_onFocusChanged);
    }
    if (oldWidget.initialMilli != widget.initialMilli &&
        !_effectiveFocus.hasFocus) {
      setMilli(widget.initialMilli);
    }
  }

  @override
  void dispose() {
    _effectiveFocus.removeListener(_onFocusChanged);
    _ownedFocusNode?.dispose();
    _controller.dispose();
    super.dispose();
  }

  /// Replaces the displayed quantity text with [milli] (or clears when `null`).
  void setMilli(int? milli) {
    _controller.text = milli == null ? '' : formatQty(milli);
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

    final int? milli = _parseSafe(_controller.text);
    if (milli != null) {
      final String formatted = formatQty(milli);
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
      final int milli = parseQty(trimmed);
      if (!widget.allowNegative && milli < 0) {
        return null;
      }
      return milli;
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
        suffixText: widget.suffixText,
        errorText: widget.errorText,
        helperText: widget.helperText,
      ),
    );
  }
}
