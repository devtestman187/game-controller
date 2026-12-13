import 'dart:math' as math;

import 'rally_rules.dart';

/// The rabbit's crossing schedule: one crossing every period, the first one
/// at a time the seed picks.
class RallyRabbit {
  RallyRabbit({required this.firstStartSeconds});

  /// Draws the phase from [rng] (one draw). The first crossing is never sooner
  /// than the warning time, so every crossing is warned in full.
  factory RallyRabbit.fromRng(math.Random rng) =>
      RallyRabbit(firstStartSeconds: RallyRules.rabbitWarnSeconds + rng.nextDouble() * RallyRules.rabbitPeriodSeconds);

  final double firstStartSeconds;

  /// When crossing [k] (from 0) begins.
  double startOf(int k) => firstStartSeconds + k * RallyRules.rabbitPeriodSeconds;

  /// The crossing under way at [time], or null.
  int? activeIndexAt(double time) {
    if (time < firstStartSeconds) return null;
    final k = ((time - firstStartSeconds) / RallyRules.rabbitPeriodSeconds).floor();
    return time < startOf(k) + RallyRules.rabbitCrossSeconds ? k : null;
  }

  bool activeAt(double time) => activeIndexAt(time) != null;

  double _nextStartAfter(double time) {
    if (time < firstStartSeconds) return firstStartSeconds;
    return startOf(((time - firstStartSeconds) / RallyRules.rabbitPeriodSeconds).floor() + 1);
  }

  /// True from 1.5 s before a crossing until it begins.
  bool warningAt(double time) {
    final start = _nextStartAfter(time);
    return time >= start - RallyRules.rabbitWarnSeconds && time < start;
  }

  /// Seconds until the crossing while warning, else 0.
  double warningRemainingAt(double time) => warningAt(time) ? _nextStartAfter(time) - time : 0;
}
