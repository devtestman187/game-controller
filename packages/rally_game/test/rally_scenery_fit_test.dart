import 'package:flutter/painting.dart' show Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';

import 'rally_paint_recorder.dart';

/// Today's scenery with the clay look off, and the City prop keys the clay look draws the verge from. The sprite path
/// that once shared this file is gone; the clay lamp halo and the clay draw budgets are measured in
/// rally_clay_scenery_test.dart. Expected values are literals from the plan (the keys, the alternation), never taken
/// from running the code under test.

const _keys = [
  'lamp',
  'pine_light',
  'ball_dark',
  'pine_dark',
  'ball_light',
  'bush_light',
  'bush_dark',
  'flower_pink',
  'flower_yellow',
  'flower_white',
  'flower_lavender',
  'hen',
  'fox',
];

final _tv = RallyStage.fit(const Size(1920, 1080));
final _items = rallyScenery(RallyTrack.loopA);

void main() {
  test('the authored verge has 25 items and every one maps to a key', () {
    expect(_items.length, 25);
    final keys = rallySceneryKeys(_items);
    expect(keys.length, 25);
    expect(keys.where((k) => k == null), isEmpty, reason: 'both authored critters are variant 0 or 2');
    expect(keys.every(_keys.contains), isTrue);
  });

  test('lamps are lamp; trees and bushes alternate by their index among their kind in the authored order', () {
    final keys = rallySceneryKeys(_items);
    List<String?> of(RallySceneryKind kind) => [
      for (var i = 0; i < _items.length; i++)
        if (_items[i].kind == kind) keys[i],
    ];
    expect(of(RallySceneryKind.lamp), ['lamp', 'lamp', 'lamp', 'lamp']);
    expect(of(RallySceneryKind.tree), [
      'pine_light',
      'ball_dark',
      'pine_dark',
      'ball_light',
      'pine_light',
      'ball_dark',
      'pine_dark',
      'ball_light',
    ]);
    expect(of(RallySceneryKind.flower), [
      'bush_light',
      'bush_dark',
      'flower_pink',
      'flower_yellow',
      'flower_white',
      'flower_lavender',
      'bush_light',
      'bush_dark',
      'flower_pink',
      'flower_yellow',
      'flower_white',
    ]);
    expect(of(RallySceneryKind.critter), ['hen', 'fox']);
  });

  test('a critter of variant 1 has no key and keeps the code critter', () {
    const one = RallySceneryItem(RallySceneryKind.critter, 5, 5, variant: 1);
    expect(rallySceneryKeys(const [one]), [null]);
  });

  test('clay off: the code scenery and its glow draw no images', () {
    for (final daylight in [false, true]) {
      final canvas = RecordingCanvas();
      paintRallyScenery(canvas, _tv, _items, daylight: daylight, withGlow: true);
      expect(canvas.draws.length, greaterThan(73), reason: 'the code scenery and its glow');
      expect(canvas.count(RecKind.image), 0);
      expect(canvas.count(RecKind.circle), greaterThan(70));
    }
  });
}
