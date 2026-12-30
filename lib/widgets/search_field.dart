import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/utils/scan_detector.dart';

/// Reusable keyboard-driven and scanner-hardened search input with dropdown
/// overlay, exact-match priority, arrow-key navigation, and autofocus retention.
class SearchField<T> extends StatefulWidget {
  const SearchField({
    required this.search,
    required this.itemBuilder,
    required this.onSelected,
    this.exactMatch,
    this.onNotFound,
    this.onBarcodeNotFound,
    this.clock,
    this.hint,
    this.autofocus = false,
    super.key,
  });

  final Future<List<T>> Function(String query) search;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final ValueChanged<T> onSelected;
  final Future<T?> Function(String query)? exactMatch;
  final VoidCallback? onNotFound;
  final ValueChanged<String>? onBarcodeNotFound;
  final DateTime Function()? clock;
  final String? hint;
  final bool autofocus;

  @override
  State<SearchField<T>> createState() => SearchFieldState<T>();
}

/// Public state allowing parent screens to refocus the search box programmatically.
class SearchFieldState<T> extends State<SearchField<T>> {
  final TextEditingController _controller = TextEditingController();
  final LayerLink _layerLink = LayerLink();
  late final FocusNode _focusNode;
  late final ScanDetector _scanDetector;

  OverlayEntry? _overlayEntry;
  List<T> _results = <T>[];
  int _highlightedIndex = 0;
  int _searchGeneration = 0;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _scanDetector = ScanDetector(clock: widget.clock);
    _focusNode = FocusNode(onKeyEvent: _handleKeyEvent);
    _focusNode.addListener(_onFocusChanged);
  }

  @override
  void dispose() {
    _removeOverlay();
    _focusNode.removeListener(_onFocusChanged);
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  /// Requests keyboard focus on the search input box.
  void focus() => _focusNode.requestFocus();

  void _onFocusChanged() {
    if (!_focusNode.hasFocus) {
      _removeOverlay();
    }
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final LogicalKeyboardKey key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape &&
        (_overlayEntry != null || _results.isNotEmpty)) {
      _clearOverlayResults();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.tab &&
        event is KeyDownEvent &&
        _scanDetector.isScan(_controller.text)) {
      _handleSubmitted(_controller.text);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowDown && _results.isNotEmpty) {
      _highlightedIndex = (_highlightedIndex + 1) % _results.length;
      _overlayEntry?.markNeedsBuild();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp && _results.isNotEmpty) {
      _highlightedIndex =
          (_highlightedIndex - 1 + _results.length) % _results.length;
      _overlayEntry?.markNeedsBuild();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Future<void> _onQueryChanged(String text) async {
    _scanDetector.onChanged(text);
    final String query = ScanDetector.cleanBarcode(text);
    final int gen = ++_searchGeneration;
    if (query.isEmpty) {
      _scanDetector.reset();
      _clearOverlayResults();
      return;
    }
    if (_scanDetector.isScan(text)) {
      _clearOverlayResults();
      return;
    }
    final List<T> matches = await widget.search(query);
    if (!mounted || gen != _searchGeneration) {
      return;
    }
    _results = matches;
    _highlightedIndex = 0;
    if (matches.isEmpty) {
      _removeOverlay();
    } else {
      _showOrUpdateOverlay();
    }
  }

  Future<void> _handleSubmitted(String raw) async {
    if (_submitting) {
      return;
    }
    final String query = ScanDetector.cleanBarcode(raw);
    if (query.isEmpty) {
      return;
    }
    final bool scanned = _scanDetector.isScan(raw);
    _submitting = true;
    try {
      final Future<T?> Function(String)? exactFn = widget.exactMatch;
      if (exactFn != null) {
        final T? exact = await exactFn(query);
        if (!mounted) {
          return;
        }
        if (exact != null) {
          _selectItem(exact);
          return;
        }
      }

      if (scanned) {
        _resetInputAfterNotFound(query);
        return;
      }

      if (_results.isNotEmpty) {
        final int idx = _highlightedIndex.clamp(0, _results.length - 1);
        _selectItem(_results[idx]);
        return;
      }

      final List<T> fresh = await widget.search(query);
      if (!mounted) {
        return;
      }
      if (fresh.isNotEmpty) {
        _selectItem(fresh.first);
      } else {
        _notifyNotFound(query);
      }
    } finally {
      _submitting = false;
      _scanDetector.reset();
      if (mounted && !_focusNode.hasFocus) {
        _focusNode.requestFocus();
      }
    }
  }

  void _resetInputAfterNotFound(String query) {
    _searchGeneration++;
    _controller.clear();
    _clearOverlayResults();
    _scanDetector.reset();
    _notifyNotFound(query);
    if (mounted) {
      _focusNode.requestFocus();
    }
  }

  void _notifyNotFound(String query) {
    if (widget.onBarcodeNotFound != null) {
      widget.onBarcodeNotFound!(query);
    } else {
      widget.onNotFound?.call();
    }
  }

  void _selectItem(T item) {
    _searchGeneration++;
    _controller.clear();
    _clearOverlayResults();
    _scanDetector.reset();
    widget.onSelected(item);
    if (mounted) {
      _focusNode.requestFocus();
    }
  }

  void _clearOverlayResults() {
    _results = <T>[];
    _highlightedIndex = 0;
    _removeOverlay();
  }

  void _showOrUpdateOverlay() {
    if (_overlayEntry != null) {
      _overlayEntry!.markNeedsBuild();
      return;
    }
    final OverlayState overlay = Overlay.of(context);
    final RenderBox? box = context.findRenderObject() as RenderBox?;
    final double width = box?.size.width ?? 360;

    _overlayEntry = OverlayEntry(
      builder: (BuildContext overlayContext) {
        final ColorScheme colors = Theme.of(overlayContext).colorScheme;
        return Positioned(
          width: width,
          child: CompositedTransformFollower(
            link: _layerLink,
            showWhenUnlinked: false,
            offset: Offset(0, (box?.size.height ?? 40) + 4),
            child: Material(
              elevation: 4,
              borderRadius: BorderRadius.circular(8),
              color: colors.surface,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 280),
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  shrinkWrap: true,
                  itemCount: _results.length,
                  itemBuilder: (BuildContext itemContext, int index) {
                    final T item = _results[index];
                    final bool highlighted = index == _highlightedIndex;
                    return InkWell(
                      onTap: () => _selectItem(item),
                      child: Container(
                        color: highlighted
                            ? colors.primaryContainer.withValues(alpha: 0.45)
                            : Colors.transparent,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        child: widget.itemBuilder(itemContext, item),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        );
      },
    );
    overlay.insert(_overlayEntry!);
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _layerLink,
      child: TextField(
        controller: _controller,
        focusNode: _focusNode,
        autofocus: widget.autofocus,
        onChanged: _onQueryChanged,
        onSubmitted: _handleSubmitted,
        decoration: InputDecoration(
          hintText: widget.hint,
          prefixIcon: const Icon(Icons.search),
        ),
      ),
    );
  }
}
