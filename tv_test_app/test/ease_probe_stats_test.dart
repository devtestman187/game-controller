import 'package:flutter_test/flutter_test.dart';

import 'support/ease_probe_stats.dart';

/// Slice B3: the pure part of the house-sprite ease probe (median, p95, and the two printed line shapes). The expected
/// values are worked out by hand from the nearest-rank rule: p95 of n sorted values is the value at rank ceil(0.95 n).
void main() {
  test('median of an odd count is the middle value, of an even count the mean of the two middle ones', () {
    expect(medianOf([5, 1, 3]), 3);
    expect(medianOf([4, 1, 3, 2]), 2.5);
    expect(medianOf([7]), 7);
  });

  test('p95 is the nearest-rank value', () {
    // 20 values 1..20: rank ceil(19) = 19, so 19.
    expect(p95Of([for (var i = 20; i >= 1; i--) i.toDouble()]), 19);
    // 36 values 1..36: rank ceil(34.2) = 35, so 35.
    expect(p95Of([for (var i = 1; i <= 36; i++) i.toDouble()]), 35);
    expect(p95Of([2.5]), 2.5);
  });

  test('median and p95 of no frames throw, so a probe that measured nothing fails', () {
    expect(() => medianOf([]), throwsStateError);
    expect(() => p95Of([]), throwsStateError);
  });

  test('the per-mode line has the fixed shape with two decimals', () {
    expect(
      probeLine(mode: 'on', time: 'night', frames: 36, medianMs: 12.345, p95Ms: 20, decodedBytes: 33554432),
      'EASE PROBE mode=on time=night n=36 median_ms=12.35 p95_ms=20.00 decoded_mb=32.00',
    );
    expect(
      probeLine(mode: 'off', time: 'day', frames: 3, medianMs: 1, p95Ms: 2, decodedBytes: 0),
      'EASE PROBE mode=off time=day n=3 median_ms=1.00 p95_ms=2.00 decoded_mb=0.00',
    );
  });

  test('the ratio line is on over off, and says n/a when the off median is zero', () {
    expect(ratioLine(onMedianMs: 15, offMedianMs: 10), 'EASE PROBE ratio on/off median=1.50');
    expect(ratioLine(onMedianMs: 15, offMedianMs: 0), 'EASE PROBE ratio on/off median=n/a');
  });
}
