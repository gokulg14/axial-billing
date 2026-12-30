/// Detects barcode scanner keyboard-wedge bursts vs manual typing.
class ScanDetector {
  ScanDetector({
    DateTime Function()? clock,
    this.minLength = 4,
    this.maxAverageGapMs = 50.0,
  }) : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  final int minLength;
  final double maxAverageGapMs;

  final List<DateTime> _timestamps = <DateTime>[];
  int _lastLength = 0;

  static final RegExp _controlCharsPattern = RegExp(r'[\x00-\x1F\x7F]');

  /// Strips leading/trailing whitespace and ASCII control characters from a scan string.
  static String cleanBarcode(String raw) =>
      raw.replaceAll(_controlCharsPattern, '').trim();

  /// Records a text-change timestamp when [text] grows.
  void onChanged(String text) {
    if (text.isEmpty) {
      reset();
      return;
    }
    if (text.length < _lastLength) {
      if (text.length < _timestamps.length) {
        _timestamps.removeRange(text.length, _timestamps.length);
      }
      _lastLength = text.length;
      return;
    }
    if (text.length > _lastLength) {
      _timestamps.add(_clock());
      _lastLength = text.length;
    }
  }

  /// Returns `true` when [text] has at least [minLength] cleaned characters typed
  /// with an average inter-character gap under [maxAverageGapMs].
  bool isScan(String text) {
    final String cleaned = cleanBarcode(text);
    if (cleaned.length < minLength || _timestamps.length < minLength) {
      return false;
    }
    final int count = _timestamps.length;
    final int spanMicros = _timestamps.last
        .difference(_timestamps.first)
        .inMicroseconds;
    final double avgGapMs = (spanMicros / 1000.0) / (count - 1);
    return avgGapMs < maxAverageGapMs;
  }

  /// Clears recorded keystroke timestamps.
  void reset() {
    _timestamps.clear();
    _lastLength = 0;
  }
}
