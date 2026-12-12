import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_life_painter.dart';
import 'package:party_host/src/city/art/city_sparkles.dart';
import 'package:party_host/src/city/rules.dart';

import 'city_art_support.dart';

/// The map sparkles (map-redesign 3d): 2 per big tree and 3 over the pond, one drawAtlas call a frame, twinkling at
/// most twice a second, and one still frame when no clock runs.
CityLayout _layout() => CityLayout.compute(size: tvSize, board: standardBoard(), rules: CityRules.standard);

/// A canvas that keeps the entry count and the colour list of each drawAtlas call; every other call is ignored.
class _AtlasRecorder implements ui.Canvas {
  final atlasCalls = <({int entries, List<ui.Color> colours})>[];

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #drawAtlas) {
      final transforms = invocation.positionalArguments[1] as List;
      final colours = invocation.positionalArguments[3] as List<ui.Color>;
      atlasCalls.add((entries: transforms.length, colours: colours));
    }
    return null;
  }
}

void main() {
  test('two sparkles on each of the 4 big trees and three over the pond', () {
    final sparkles = citySparkles(_layout().stage);
    final perLandmark = <int, int>{};
    for (final s in sparkles) {
      perLandmark.update(s.landmark, (n) => n + 1, ifAbsent: () => 1);
    }
    expect(perLandmark, {0: 2, 1: 2, 2: 2, 3: 2, 4: 3});
    expect(sparkles.length, 11);
  });

  test('all sparkles go in one drawAtlas call per frame: 11 stars by day, 22 entries at night (star and halo)', () {
    final layout = _layout();
    for (final daylight in [true, false]) {
      final canvas = _AtlasRecorder();
      CityLifePainter(layout: layout, daylight: daylight).paint(canvas, tvSize);
      expect(canvas.atlasCalls.length, 1, reason: 'daylight: $daylight');
      expect(canvas.atlasCalls.single.entries, daylight ? 11 : 22, reason: 'daylight: $daylight');
    }
  });

  test('the state holds inside a 0.5 s bucket and changes at most twice a second', () {
    final field = CitySparkleField(_layout().stage);
    expect(field.at(0.1).alphas, field.at(0.45).alphas);
    var changes = 0;
    var previous = field.at(0).alphas;
    for (var i = 1; i <= 240; i++) {
      final now = field.at(i / 60).alphas;
      if (!listEquals(now, previous)) changes++;
      previous = now;
    }
    // Four seconds at 60 frames a second: between 1 and 8 changes (at most 2 a second).
    expect(changes, inInclusiveRange(1, 8));
    // One working-out per bucket: buckets 0 to 8 over the four seconds.
    expect(field.recomputes, lessThanOrEqualTo(9));
  });

  test('with no clock the life painter draws one still frame: the sparkle colours are the same on every paint', () {
    final painter = CityLifePainter(layout: _layout());
    expect(painter.clock, isNull);
    final first = _AtlasRecorder();
    painter.paint(first, tvSize);
    final second = _AtlasRecorder();
    painter.paint(second, tvSize);
    expect(second.atlasCalls.single.colours, first.atlasCalls.single.colours);
  });
}
