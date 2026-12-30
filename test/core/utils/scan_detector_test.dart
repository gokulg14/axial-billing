import 'package:axial_billing/core/utils/scan_detector.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ScanDetector detects fast input (4+ chars, <50ms gap), rejects slow/short input, handles reset and control chars', () {
    DateTime now = DateTime(2026, 11, 23, 10, 0, 0);
    final ScanDetector detector = ScanDetector(clock: () => now);

    // Short input (3 chars fast) -> false.
    detector.onChanged('A');
    now = now.add(const Duration(milliseconds: 10));
    detector.onChanged('AX');
    now = now.add(const Duration(milliseconds: 10));
    detector.onChanged('AX0');
    expect(detector.isScan('AX0'), isFalse);

    // 4th char arrives fast (<50 ms) -> true.
    now = now.add(const Duration(milliseconds: 10));
    detector.onChanged('AX00');
    expect(detector.isScan('AX00'), isTrue);

    // Control characters and outer spaces are stripped cleanly.
    expect(ScanDetector.cleanBarcode(' \rAX00\n\t '), 'AX00');
    expect(detector.isScan(' \x02AX00\x03 '), isTrue);

    // reset clears timestamps -> false until 4 new fast chars arrive.
    detector.reset();
    expect(detector.isScan('AX00'), isFalse);

    // Slow typing (>=50 ms average gap) -> false.
    detector.onChanged('T');
    now = now.add(const Duration(milliseconds: 120));
    detector.onChanged('Te');
    now = now.add(const Duration(milliseconds: 120));
    detector.onChanged('Tea');
    now = now.add(const Duration(milliseconds: 120));
    detector.onChanged('Tea ');
    expect(detector.isScan('Tea '), isFalse);
  });
}
