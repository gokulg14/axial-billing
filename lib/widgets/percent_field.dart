import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../services/tax_rate_service.dart';

/// Desktop percentage input accepting 0..100 with up to 2 decimals,
/// emitting hundredths of a percent (`percentX100`: `10%` -> `1000`).
class PercentField extends StatefulWidget {
  const PercentField({
    required this.label,
    required this.onChanged,
    this.initialPercentX100,
    this.enabled = true,
    this.autofocus = false,
    this.errorText,
    this.textInputAction = TextInputAction.next,
    this.onSubmitted,
    this.focusNode,
    super.key,
  });

  final String label;
  final ValueChanged<int?> onChanged;
  final int? initialPercentX100;
  final bool enabled;
  final bool autofocus;
  final String? errorText;
  final TextInputAction textInputAction;
  final VoidCallback? onSubmitted;
  final FocusNode? focusNode;

  @override
  State<PercentField> createState() => PercentFieldState();
}

/// Public state exposing [setPercentX100] for programmatic updates.
class PercentFieldState extends State<PercentField> {
  late final TextEditingController _controller;
  FocusNode? _ownedFocusNode;

  FocusNode get _effectiveFocus => widget.focusNode ?? _ownedFocusNode!;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.initialPercentX100 != null
          ? _formatPlain(widget.initialPercentX100!)
          : '',
    );
    if (widget.focusNode == null) {
      _ownedFocusNode = FocusNode();
    }
    _effectiveFocus.addListener(_onFocusChanged);
  }

  @override
  void didUpdateWidget(covariant PercentField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      final FocusNode previousFocus = oldWidget.focusNode ?? _ownedFocusNode!;
      previousFocus.removeListener(_onFocusChanged);
      if (widget.focusNode == null && _ownedFocusNode == null) {
        _ownedFocusNode = FocusNode();
      }
      _effectiveFocus.addListener(_onFocusChanged);
    }
    if (oldWidget.initialPercentX100 != widget.initialPercentX100 &&
        !_effectiveFocus.hasFocus) {
      setPercentX100(widget.initialPercentX100);
    }
  }

  @override
  void dispose() {
    _effectiveFocus.removeListener(_onFocusChanged);
    _ownedFocusNode?.dispose();
    _controller.dispose();
    super.dispose();
  }

  /// Replaces displayed text with formatted [percentX100], or clears if `null`.
  void setPercentX100(int? percentX100) {
    _controller.text = percentX100 == null ? '' : _formatPlain(percentX100);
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

    final int? parsed = _parseSafe(_controller.text);
    if (parsed != null) {
      final String formatted = _formatPlain(parsed);
      if (_controller.text != formatted) {
        _controller.text = formatted;
      }
    }
  }

  static String _formatPlain(int percentX100) {
    final String withSign = formatTaxPercent(percentX100);
    return withSign.endsWith('%')
        ? withSign.substring(0, withSign.length - 1)
        : withSign;
  }

  int? _parseSafe(String raw) {
    final String trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    try {
      return parseTaxPercent(trimmed);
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
        suffixText: '%',
        errorText: widget.errorText,
      ),
    );
  }
}
