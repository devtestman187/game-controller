import 'dart:ui' show Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';

import 'rally_paint_recorder.dart';

// Three plants whose sprite keys are, by the authored rule, pine_light, ball_dark (trees 0 and 1) and bush_light (the
// first bush).
const _items = [
  RallySceneryItem(RallySceneryKind.tree, 5, 6),
  RallySceneryItem(RallySceneryKind.tree, 7, 6),
  RallySceneryItem(RallySceneryKind.flower, 4, 4),
];

void _frame(RallyClayScenery clay, RallyStage stage, {bool daylight = true, double time = 0}) {
  paintRallyScenery(RecordingCanvas(), stage, _items, time: time, daylight: daylight, clay: clay);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final stage = RallyStage.fit(const Size(1920, 1080));
  final small = RallyStage.fit(const Size(960, 540));

  test('the cache is built once per size and light, not once per frame', () {
    final clay = RallyClayScenery();
    addTearDown(clay.dispose);
    for (var i = 0; i < 5; i++) {
      _frame(clay, stage, time: i * 0.1);
    }
    // Three distinct plants (pine_light, ball_dark, bush_light): three builds in five frames.
    expect(clay.buildCount, 3);
    expect(clay.liveCount, 3);
  });

  test('a new board unit rebuilds the plants and disposes the old images', () {
    final clay = RallyClayScenery();
    addTearDown(clay.dispose);
    _frame(clay, stage);
    final old = clay.imageFor('pine_light', daylight: true, unit: stage.unit)!;
    expect(old.debugDisposed, isFalse);
    _frame(clay, small);
    expect(old.debugDisposed, isTrue);
    expect(clay.buildCount, 6);
    expect(clay.liveCount, 3);
  });

  test('a change of light rebuilds the plants and disposes the old images', () {
    final clay = RallyClayScenery();
    addTearDown(clay.dispose);
    _frame(clay, stage);
    final day = clay.imageFor('bush_light', daylight: true, unit: stage.unit)!;
    _frame(clay, stage, daylight: false);
    expect(day.debugDisposed, isTrue);
    expect(clay.buildCount, 6);
    expect(clay.liveCount, 3);
  });

  test('a new device pixel ratio rebuilds and disposes', () {
    final clay = RallyClayScenery();
    addTearDown(clay.dispose);
    _frame(clay, stage);
    final a = clay.imageFor('ball_dark', daylight: true, unit: stage.unit)!;
    clay.devicePixelRatio = 2;
    _frame(clay, stage);
    expect(a.debugDisposed, isTrue);
    final b = clay.imageFor('ball_dark', daylight: true, unit: stage.unit)!;
    // Twice the pixels for the same picture (within the one pixel the size is rounded up by).
    expect(b.width, inInclusiveRange(2 * a.width - 2, 2 * a.width + 2));
  });

  test('dispose frees every image', () {
    final clay = RallyClayScenery();
    _frame(clay, stage);
    final image = clay.imageFor('pine_light', daylight: true, unit: stage.unit)!;
    clay.dispose();
    expect(image.debugDisposed, isTrue);
    expect(clay.liveCount, 0);
  });

  test('all ten plant keys have a picture of their own, no larger than the tile ratio allows', () {
    final clay = RallyClayScenery();
    addTearDown(clay.dispose);
    const keys = [
      'pine_light',
      'pine_dark',
      'ball_light',
      'ball_dark',
      'bush_light',
      'bush_dark',
      'flower_pink',
      'flower_yellow',
      'flower_white',
      'flower_lavender',
    ];
    for (final k in keys) {
      final image = clay.build(k, daylight: true, unit: stage.unit);
      expect(image.image.width, greaterThan(8), reason: k);
      // Nothing is taller than 2 tiles or wider than 1 tile at one pixel per design unit.
      expect(image.image.height, lessThan(2 * rallyTileUnits), reason: k);
      expect(image.image.width, lessThan(rallyTileUnits), reason: k);
      // The foot lies inside the picture.
      expect(image.anchor.dx, inInclusiveRange(0, image.image.width.toDouble()), reason: k);
      expect(image.anchor.dy, inInclusiveRange(0, image.image.height.toDouble()), reason: k);
      image.image.dispose();
    }
  });

  test('without the clay cache nothing is built (switch off)', () {
    final clay = RallyClayScenery();
    addTearDown(clay.dispose);
    paintRallyScenery(RecordingCanvas(), stage, _items, daylight: true);
    expect(clay.buildCount, 0);
  });

  test('lamps and critters are left to today\'s drawing under the clay cache', () {
    final clay = RallyClayScenery();
    addTearDown(clay.dispose);
    const other = [RallySceneryItem(RallySceneryKind.lamp, 3, 6), RallySceneryItem(RallySceneryKind.critter, 5, 5)];
    final canvas = RecordingCanvas();
    paintRallyScenery(canvas, stage, other, daylight: true, clay: clay);
    expect(clay.buildCount, 0);
    expect(canvas.draws, isNotEmpty);
  });
}
