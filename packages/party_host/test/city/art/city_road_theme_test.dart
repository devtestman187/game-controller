import 'dart:ui' as ui;

import 'package:flutter/painting.dart' show HSVColor;
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_road_theme.dart';

const _slotPatterns = <RoadPattern>[
  RoadPattern.chevrons,
  RoadPattern.stripes,
  RoadPattern.harlequin,
  RoadPattern.dots,
  RoadPattern.hearts,
  RoadPattern.zigzags,
];

double _channel(double v) => v * 255;

double _luma(ui.Color c) => 0.299 * _channel(c.r) + 0.587 * _channel(c.g) + 0.114 * _channel(c.b);

double _meanLuma(CityRoadTheme t) => (_luma(t.main) + _luma(t.dark) + _luma(t.accent) + _luma(t.cream)) / 4;

Map<int, int> _eight() => {
  for (var i = 0; i < 8; i++) i: const [0, 1, 2, 3, 4, 5, 0, 0][i],
};

void main() {
  test('eight players with three of one slot get eight distinct patterns', () {
    final themes = cityRoadThemes(_eight());
    final patterns = [for (var s = 0; s < 8; s++) themes[s]!.pattern];
    expect(patterns.toSet().length, 8);
    expect(patterns.take(6).toList(), _slotPatterns);
    expect(patterns[6], RoadPattern.stars);
    expect(patterns[7], RoadPattern.checkerboard);
  });

  test('the first wearer of a slot gets that slot pattern', () {
    final themes = cityRoadThemes({0: 3, 1: 5});
    expect(themes[0]!.pattern, RoadPattern.dots);
    expect(themes[1]!.pattern, RoadPattern.zigzags);
  });

  test('a repeat wearer keeps its own slot colours with a free pattern', () {
    final themes = cityRoadThemes(_eight());
    expect(themes[6]!.slot, 0);
    expect(themes[6]!.main, themes[0]!.main);
    expect(themes[6]!.lampHex, themes[0]!.lampHex);
    expect(themes[6]!.blocker, SunBlocker.kite);
    expect(themes[7]!.blocker, SunBlocker.tent);
  });

  test('a repeat takes an unused slot pattern after stars and checkerboard, never a later wearer pattern', () {
    final themes = cityRoadThemes({0: 0, 1: 0, 2: 0, 3: 0, 4: 1});
    final patterns = [for (var s = 0; s < 5; s++) themes[s]!.pattern];
    expect(patterns.toSet().length, 5);
    expect(themes[4]!.pattern, RoadPattern.stripes);
    expect(themes[3]!.pattern, isNot(RoadPattern.stripes));
  });

  test('unseated seats have no theme', () {
    final themes = cityRoadThemes({0: 1, 2: 4});
    expect(themes.length, 8);
    expect(themes[1], isNull);
    expect(themes[3], isNull);
    expect(themes[7], isNull);
    expect(themes[0], isNotNull);
    expect(themes[2]!.pattern, RoadPattern.hearts);
    expect(cityWarmWhiteLamp, const ui.Color(0xFFFFF1D6));
  });

  test('insertion order of the map does not change the result', () {
    final forward = {
      for (var i = 0; i < 8; i++) i: const [0, 1, 2, 3, 4, 5, 0, 0][i],
    };
    final backward = {
      for (var i = 7; i >= 0; i--) i: const [0, 1, 2, 3, 4, 5, 0, 0][i],
    };
    expect(cityRoadThemes(backward), cityRoadThemes(forward));
  });

  test('the result is a function of the map only', () {
    expect(cityRoadThemes(_eight()), cityRoadThemes(_eight()));
  });

  test('Teal is lighter than Blue by at least 10 mean grey levels', () {
    final themes = cityRoadThemes({for (var i = 0; i < 6; i++) i: i});
    final blue = themes[0]!;
    final teal = themes[3]!;
    expect((_meanLuma(teal) - _meanLuma(blue)).abs(), greaterThanOrEqualTo(10));
    expect(_meanLuma(teal), greaterThan(_meanLuma(blue)));
  });

  test('the six slot themes keep recognizable main hues', () {
    final themes = cityRoadThemes({for (var i = 0; i < 6; i++) i: i});
    // Blue, Orange, Purple, Teal, Pink, Yellow: expected hue degrees and a tolerance.
    const expected = <(double, double)>[(215, 20), (28, 15), (258, 20), (168, 20), (335, 20), (46, 15)];
    for (var i = 0; i < 6; i++) {
      final hue = HSVColor.fromColor(themes[i]!.main).hue;
      var d = (hue - expected[i].$1).abs();
      if (d > 180) d = 360 - d;
      expect(d, lessThanOrEqualTo(expected[i].$2), reason: 'slot $i hue $hue');
    }
  });

  test('lamp hexes of the six slot themes are distinct', () {
    final themes = cityRoadThemes({for (var i = 0; i < 6; i++) i: i});
    expect({for (var i = 0; i < 6; i++) themes[i]!.lampHex}.length, 6);
  });

  test('eight themes have eight distinct blockers', () {
    final themes = cityRoadThemes(_eight());
    expect({for (var s = 0; s < 8; s++) themes[s]!.blocker}.length, 8);
  });
}
