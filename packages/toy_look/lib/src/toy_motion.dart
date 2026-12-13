/// The shared motion math of the boards (lighting standard L1): the golden-ratio hash, the breeze, and the sways of the
/// small trees, the bushes and the big trees. Pure functions of time and seed: at t = 0 every sway is 0.
///
/// These are the City's functions moved as they were (the same arithmetic, so the same bits); City keeps its names and
/// calls these. A later board takes them from here.
library;

import 'dart:math' as math;
import 'dart:ui' show Offset;

/// The golden-ratio conjugate: the step of the seeded hash.
const toyGolden = 0.6180339887498949;

/// The fractional part of [x] (0 to 1, also for negative x).
double toyFract(double x) => x - x.floorToDouble();

/// How far a crown sways at most, in design units, and a bush's top; the bush's period is shorter.
const toyTreeSwayUnits = 3.0;
const toyBushSwayUnits = 1.2;

/// A tree's sway period is 3 to 5 s, a bush's 1.2 to 2.0 s.
const toyTreePeriodMin = 3.0;
const toyTreePeriodSpread = 2.0;
const toyBushPeriodMin = 1.2;
const toyBushPeriodSpread = 0.8;

/// A tree's reach is 0.6 to 1 of the full sway, so the trees do not move in step; the same for bushes.
const _reachMin = 0.6;
const _reachSpread = 0.4;

/// A bush's seed is its index plus this, so its breeze differs from a tree's of the same index.
const _bushBreezeSeed = 100;

/// How long one sway of each big tree takes, in seconds, in the order of the big tree cells. They differ so the trees
/// never sway in step.
const toyBigTreeSwayPeriods = [5.0, 5.6, 6.2, 6.8];

/// The canopy half-width of a big tree in design units (34 times its scale of 2.5), used for the largest lean.
const _bigTreeCanopyRadiusUnits = 34.0 * 2.5;

/// The largest lean of a canopy, in radians. A canopy leans about its trunk top, so its top edge moves by half of what
/// a small tree's crown does ([toyTreeSwayUnits]), measured at the canopy's edge.
const toyBigTreeMaxSwayAngle = 0.5 * toyTreeSwayUnits / _bigTreeCanopyRadiusUnits;

/// The shared breeze at clock time [t] for [seed]: a sine from -1 to 1 that is 0 at t = 0, with a period seeded
/// between [minPeriod] and [minPeriod] + [spreadPeriod] seconds (3 to 5 s by default). A pure function.
double toyBreeze(double t, int seed, {double minPeriod = toyTreePeriodMin, double spreadPeriod = toyTreePeriodSpread}) {
  final period = minPeriod + spreadPeriod * toyFract((seed + 1) * toyGolden);
  return math.sin(2 * math.pi * t / period);
}

/// How far tree [index]'s crown has moved from its rest at [t], in design units (horizontal, up to
/// [toyTreeSwayUnits]); zero at t = 0.
Offset toyTreeSway(double t, int index) {
  final reach = _reachMin + _reachSpread * toyFract((index + 3) * toyGolden);
  return Offset(toyTreeSwayUnits * reach * toyBreeze(t, index), 0);
}

/// How far bush [index]'s top has moved from its rest at [t], in design units (up to [toyBushSwayUnits], with a
/// period of 1.2 to 2.0 s); zero at t = 0.
Offset toyBushSway(double t, int index) {
  final reach = _reachMin + _reachSpread * toyFract((index + 5) * toyGolden);
  final breeze = toyBreeze(t, index + _bushBreezeSeed, minPeriod: toyBushPeriodMin, spreadPeriod: toyBushPeriodSpread);
  return Offset(toyBushSwayUnits * reach * breeze, 0);
}

/// The lean of the canopy of big tree [index] (its place in [toyBigTreeSwayPeriods]) at map-clock time [t]: a sine of
/// the tree's own period with no phase, so it is exactly 0 at t = 0. Positive leans the top to the right.
double toyBigTreeSwayAngle(double t, int index) =>
    toyBigTreeMaxSwayAngle * math.sin(2 * math.pi * t / toyBigTreeSwayPeriods[index]);

/// A lamp's flicker period is [toyLampFlickerBaseSeconds] plus up to [toyLampFlickerSpreadSeconds], seeded.
const toyLampFlickerBaseSeconds = 1.6;
const toyLampFlickerSpreadSeconds = 1.5;

/// The lamp's flicker sine at clock time [t] for [seed]: a sine from -1 to 1 on the seeded period. It is 0 at t = 0, so
/// the still frame has no flicker. A pure function.
double toyLampFlicker(
  double t,
  int seed, {
  double base = toyLampFlickerBaseSeconds,
  double spread = toyLampFlickerSpreadSeconds,
}) {
  final period = base + spread * toyFract((seed + 1) * toyGolden);
  return math.sin(2 * math.pi * t / period);
}

/// A window light's flicker at clock time [t] on [phase] (a seeded fraction): a sine on a period of [periodBase] plus
/// up to [periodSpread] seconds (the period is seeded by the phase times 7), around [flickerBase] with [flickerDepth]
/// either side. Unclamped; a caller clamps it to 0 to 1 when it needs to.
double toyWindowPulse(
  double t,
  double phase,
  double periodBase,
  double periodSpread,
  double flickerBase,
  double flickerDepth,
) {
  final period = periodBase + periodSpread * toyFract(phase * 7);
  return flickerBase + flickerDepth * math.sin(2 * math.pi * (t / period + phase));
}
