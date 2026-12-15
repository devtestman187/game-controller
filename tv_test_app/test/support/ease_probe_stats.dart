/// The pure part of the house-sprite ease probe (tv_test_app/integration_test/city_house_ease_probe_emu_test.dart):
/// the statistics and the two lines it prints. Kept here so a host-machine test can check them without a device.
library;

import 'dart:math' as math;

/// The median of [values]; throws a [StateError] when there are none (a probe that measured nothing must fail).
double medianOf(List<double> values) {
  if (values.isEmpty) throw StateError('no frames were measured');
  final sorted = [...values]..sort();
  final mid = sorted.length ~/ 2;
  return sorted.length.isOdd ? sorted[mid] : (sorted[mid - 1] + sorted[mid]) / 2;
}

/// The 95th percentile of [values] by the nearest-rank rule: the value at rank ceil(0.95 n) of the sorted list.
double p95Of(List<double> values) {
  if (values.isEmpty) throw StateError('no frames were measured');
  final sorted = [...values]..sort();
  return sorted[math.max(0, (0.95 * sorted.length).ceil() - 1)];
}

/// One mode's result line.
String probeLine({
  required String mode,
  required String time,
  required int frames,
  required double medianMs,
  required double p95Ms,
  required int decodedBytes,
}) =>
    'EASE PROBE mode=$mode time=$time n=$frames median_ms=${medianMs.toStringAsFixed(2)} '
    'p95_ms=${p95Ms.toStringAsFixed(2)} decoded_mb=${(decodedBytes / (1024 * 1024)).toStringAsFixed(2)}';

/// The closing line: how much slower the median is with the switch on.
String ratioLine({required double onMedianMs, required double offMedianMs}) =>
    'EASE PROBE ratio on/off median=${offMedianMs <= 0 ? 'n/a' : (onMedianMs / offMedianMs).toStringAsFixed(2)}';
