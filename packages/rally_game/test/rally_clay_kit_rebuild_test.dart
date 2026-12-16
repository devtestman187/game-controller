import 'dart:ui' show Canvas, PictureRecorder, Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';

// The clay kit's rebuild counters: one per cache, counted when the cache's key (light, board unit, pixel ratio and, for
// the ground, the track) changes. A frame with the same key adds nothing.

const _items = [
  RallySceneryItem(RallySceneryKind.tree, 5, 6),
  RallySceneryItem(RallySceneryKind.tree, 7, 6),
  RallySceneryItem(RallySceneryKind.flower, 4, 4),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final track = RallyTrack.loopA;
  final big = RallyStage.fit(const Size(1920, 1080));
  final small = RallyStage.fit(const Size(960, 540));

  test('the ground rebuilds once for the same stage painted 10 times', () {
    final kit = RallyClayKit();
    addTearDown(kit.dispose);
    for (var i = 0; i < 10; i++) {
      kit.ground.paint(Canvas(PictureRecorder()), big, track, daylight: true);
    }
    expect(kit.groundRebuilds, 1);
  });

  test('the ground rebuilds again for a new board unit', () {
    final kit = RallyClayKit();
    addTearDown(kit.dispose);
    kit.ground.paint(Canvas(PictureRecorder()), big, track, daylight: true);
    kit.ground.paint(Canvas(PictureRecorder()), small, track, daylight: true);
    expect(kit.groundRebuilds, 2);
  });

  test('the scenery rebuilds once for the same stage painted 10 times', () {
    final kit = RallyClayKit();
    addTearDown(kit.dispose);
    for (var i = 0; i < 10; i++) {
      paintRallyScenery(Canvas(PictureRecorder()), big, _items, daylight: true, clay: kit.scenery);
    }
    expect(kit.sceneryRebuilds, 1);
  });

  test('the scenery rebuilds again for a new board unit', () {
    final kit = RallyClayKit();
    addTearDown(kit.dispose);
    paintRallyScenery(Canvas(PictureRecorder()), big, _items, daylight: true, clay: kit.scenery);
    paintRallyScenery(Canvas(PictureRecorder()), small, _items, daylight: true, clay: kit.scenery);
    expect(kit.sceneryRebuilds, 2);
  });

  test('a new pixel ratio rebuilds both caches', () {
    final kit = RallyClayKit();
    addTearDown(kit.dispose);
    kit.ground.paint(Canvas(PictureRecorder()), big, track, daylight: true);
    paintRallyScenery(Canvas(PictureRecorder()), big, _items, daylight: true, clay: kit.scenery);
    kit.devicePixelRatio = 2;
    kit.ground.paint(Canvas(PictureRecorder()), big, track, daylight: true);
    paintRallyScenery(Canvas(PictureRecorder()), big, _items, daylight: true, clay: kit.scenery);
    expect(kit.groundRebuilds, 2);
    expect(kit.sceneryRebuilds, 2);
  });
}
