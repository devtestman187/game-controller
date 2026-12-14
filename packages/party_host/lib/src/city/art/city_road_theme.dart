import 'dart:ui' show Color;

/// The eight road patterns. Pattern shape is the main key (colour-blind players find a road by shape).
enum RoadPattern { chevrons, stripes, harlequin, dots, hearts, zigzags, stars, checkerboard }

/// The sun blocker that stands on a road by day. It follows the pattern, not the colour.
enum SunBlocker { parasol, awning, sail, pagoda, flowerUmbrella, sunHat, kite, tent }

/// The lamp light of an unseated or unbuilt road: warm white.
const cityWarmWhiteLamp = Color(0xFFFFF1D6);

/// The six slot patterns, in slot order: Blue, Orange, Purple, Teal, Pink, Yellow.
const _slotPatterns = <RoadPattern>[
  RoadPattern.chevrons,
  RoadPattern.stripes,
  RoadPattern.harlequin,
  RoadPattern.dots,
  RoadPattern.hearts,
  RoadPattern.zigzags,
];

/// The two extra patterns, handed to repeat wearers first.
const _extraPatterns = <RoadPattern>[RoadPattern.stars, RoadPattern.checkerboard];

/// Blocker per pattern, indexed by [RoadPattern.index].
const _blockers = <SunBlocker>[
  SunBlocker.parasol, // chevrons
  SunBlocker.awning, // stripes
  SunBlocker.pagoda, // harlequin
  SunBlocker.sail, // dots
  SunBlocker.flowerUmbrella, // hearts
  SunBlocker.sunHat, // zigzags
  SunBlocker.kite, // stars
  SunBlocker.tent, // checkerboard
];

/// One slot's colours: main, dark, accent, cream and lamp light.
typedef _Colours = (Color, Color, Color, Color, Color);

/// The colour sets in slot order: Blue, Orange, Purple, Teal, Pink, Yellow. These are the proposal's hexes with the
/// nudges below; every other colour is the proposal's own.
///
/// - Blue is deeper than the proposal, so it reads apart from Teal in grey (mean luminance 10+ apart).
/// - Teal is lighter than the proposal, for the same grey separation.
/// - (2g) Blue cream, Purple dark and Yellow dark are changed from the proposal so the day grey test holds without
///   pools.
/// - Pink cream is FFE0EE, not the proposal's FFF0F6: with dimmer night pools its near-white pattern crowded the
///   night board (all channels above 230).
const _slotColours = <_Colours>[
  (Color(0xFF2468CE), Color(0xFF053A8A), Color(0xFFFFC93C), Color(0xFFB0CCF6), Color(0xFF7DB8FF)), // Blue
  (Color(0xFFF58427), Color(0xFFA53E0C), Color(0xFFFFC93C), Color(0xFFFFF1D6), Color(0xFFFFB347)), // Orange
  (Color(0xFF8B5CF6), Color(0xFF40208C), Color(0xFFFFE066), Color(0xFFE9DDFF), Color(0xFFB58CFF)), // Purple
  (Color(0xFF3CE2C8), Color(0xFF1FB097), Color(0xFFFF6F91), Color(0xFFFFF3D6), Color(0xFF4DF0D0)), // Teal
  (Color(0xFFFF5FA2), Color(0xFFB8326E), Color(0xFF7DF9FF), Color(0xFFFFE0EE), Color(0xFFFF8CC6)), // Pink
  (Color(0xFFFFD23F), Color(0xFFD6A200), Color(0xFF3A8DFF), Color(0xFFFFFBE6), Color(0xFFFFE66D)), // Yellow
];

/// A road's look, composed of the colours of the player colour slot worn plus a pattern; the blocker follows
/// the pattern. A repeat wearer of a slot keeps their own slot's colours and lamp but gets a free pattern.
///
/// [slot] counts 0 to 5 in the order Blue, Orange, Purple, Teal, Pink, Yellow, as in the city palette. A toy
/// character's `colourSlot` counts 1 to 6, so callers pass `colourSlot - 1`.
class CityRoadTheme {
  const CityRoadTheme(this.slot, this.pattern) : assert(slot >= 0 && slot < 6, 'slot is 0 to 5');

  final int slot;
  final RoadPattern pattern;

  Color get main => _slotColours[slot].$1;
  Color get dark => _slotColours[slot].$2;
  Color get accent => _slotColours[slot].$3;
  Color get cream => _slotColours[slot].$4;

  /// The lamp light colour of this road at night.
  Color get lampHex => _slotColours[slot].$5;

  /// The day sun blocker, chosen by [pattern].
  SunBlocker get blocker => _blockers[pattern.index];

  @override
  bool operator ==(Object other) => other is CityRoadTheme && other.slot == slot && other.pattern == pattern;

  @override
  int get hashCode => Object.hash(slot, pattern);

  @override
  String toString() => 'CityRoadTheme($slot, ${pattern.name})';
}

/// The theme of each seat 0 to [seatCount] - 1, from [slotBySeat] (seat to slot 0 to 5; absent = unseated).
///
/// An unseated seat maps to null: the caller draws it unchanged with [cityWarmWhiteLamp]. Seats are walked in
/// ascending order, so the result depends only on the map's contents, never on its insertion order. The first
/// wearer of a slot gets that slot's pattern. A later wearer of a slot already worn takes the first free of
/// stars, checkerboard, then the slot patterns in slot order, never one that a seated slot owns. The colours
/// and lamp stay those of the slot they wear.
Map<int, CityRoadTheme?> cityRoadThemes(Map<int, int> slotBySeat, {int seatCount = 8}) {
  final reserved = {for (final slot in slotBySeat.values) _slotPatterns[slot]};
  final used = <RoadPattern>{};
  final wornSlots = <int>{};
  final pool = [..._extraPatterns, ..._slotPatterns.where((p) => !reserved.contains(p))];
  final result = <int, CityRoadTheme?>{};
  for (var seat = 0; seat < seatCount; seat++) {
    final slot = slotBySeat[seat];
    if (slot == null) {
      result[seat] = null;
      continue;
    }
    RoadPattern pattern;
    if (wornSlots.add(slot)) {
      pattern = _slotPatterns[slot];
    } else {
      pattern = pool.firstWhere((p) => !used.contains(p), orElse: () => _slotPatterns[slot]);
    }
    used.add(pattern);
    result[seat] = CityRoadTheme(slot, pattern);
  }
  return result;
}
