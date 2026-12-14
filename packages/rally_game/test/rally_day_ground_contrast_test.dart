import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toy_look/toy_look.dart';

/// T6 (docs/design/lighting.md): cars and items stay distinct on the light day ground. The readability standard
/// (docs/kid-readability.md) names 4.5:1 for text and icons and has no number for plain marks, so a mark uses 3:1 here
/// (the WCAG 2.1 floor for graphics).
///
/// The pastel car bodies and item fills measure under 3:1 against the day road (1.2:1 to 2.4:1 for cars), so what keeps a
/// car or item distinct on the light ground is its ink outline (the car painter strokes its hull with the look's ink, the
/// items with CityPalette.ink at normal detail). That outline is what these tests measure. The fill numbers are the
/// report of the slice that wrote this file; whether to change a body color or the ground is the owner's and main's call.
const _floor = 3.0;

/// WCAG 2 contrast ratio of two opaque colors.
double _ratio(Color a, Color b) {
  double lum(Color c) {
    double lin(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
    return 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b);
  }

  final hi = math.max(lum(a), lum(b));
  final lo = math.min(lum(a), lum(b));
  return (hi + 0.05) / (lo + 0.05);
}

/// What the day board has under the cars and items: the day road, the day grass pair, the day backdrop.
const _dayGround = <String, Color>{
  'day road': CityDayPalette.road,
  'day grass light': CityDayPalette.grassLight,
  'day grass dark': CityDayPalette.grassDark,
  'day backdrop': CityDayPalette.backdrop,
};

void main() {
  test('the car outline stays 3:1 off the day road, the day grass and the day backdrop', () {
    final outline = ToyColors.sunny.ink;
    final failures = <String>[];
    for (final MapEntry(key: name, value: ground) in _dayGround.entries) {
      final r = _ratio(outline, ground);
      if (r < _floor) failures.add('car outline on $name ${r.toStringAsFixed(2)}:1');
    }
    expect(failures, isEmpty, reason: failures.join('\n'));
  });

  test('the item outline stays 3:1 off the day road', () {
    final r = _ratio(CityPalette.ink, CityDayPalette.road);
    expect(r, greaterThanOrEqualTo(_floor), reason: 'item outline on the day road ${r.toStringAsFixed(2)}:1');
  });

  test('the fill-vs-ground ratios are recorded in the output, not asserted (L3b-7)', () {
    // The board now paints CityDayPalette grass (rally_track_painter.dart), so these are the real day grounds.
    final fills = <String, Color>{
      for (var slot = ToyCharacter.firstSlot; slot <= ToyCharacter.lastSlot; slot++)
        'car slot $slot body': ToyColors.sunny.player(slot),
      'item warn': CityPalette.warn,
      'item gold': CityPalette.gold,
      'item sky': CityPalette.sky,
      'item water': CityPalette.water,
      'item paper': CityPalette.paper,
    };
    final ground = {
      'day road': CityDayPalette.road,
      'day grass light': CityDayPalette.grassLight,
      'day grass dark': CityDayPalette.grassDark,
    };
    for (final MapEntry(key: name, value: fill) in fills.entries) {
      final parts = [
        for (final MapEntry(key: g, value: color) in ground.entries) '$g ${_ratio(fill, color).toStringAsFixed(2)}:1',
      ];
      // ignore: avoid_print
      print('fill-vs-ground $name: ${parts.join(', ')}');
    }
  });

  test('every car body is told apart from the ink outline by 3:1, so the outline reads on the body', () {
    final failures = <String>[];
    for (var slot = ToyCharacter.firstSlot; slot <= ToyCharacter.lastSlot; slot++) {
      final r = _ratio(ToyColors.sunny.player(slot), ToyColors.sunny.ink);
      if (r < _floor) failures.add('car slot $slot body on its outline ${r.toStringAsFixed(2)}:1');
    }
    expect(failures, isEmpty, reason: failures.join('\n'));
  });
}
