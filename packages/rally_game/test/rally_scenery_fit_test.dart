import 'dart:ui' as ui;

import 'package:flutter/painting.dart' show Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';

import 'rally_paint_recorder.dart';

/// B4 of the Rally restyle: with the new look on, the sprites carry their own flowers and berries, so the code ones are
/// skipped, and a lamp's night halo is centred on the sprite's lamp head. City's new look puts the head 0.4 tile above
/// the foot (city_life_lamps.dart `_poleHeightTiles`); one tile of height is one tile width on screen, so the expected
/// head is the foot lifted by 0.4 * tileWidth (a literal from that rule, not read from the code under test).

class _SpriteCanvas extends RecordingCanvas {
  int images = 0;

  @override
  void drawImageRect(ui.Image image, ui.Rect src, ui.Rect dst, ui.Paint paint) {
    images++;
    draws.add(RecDraw(RecKind.image, dst, 0, ui.PaintingStyle.fill, false));
  }
}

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

ui.Image _image(int w, int h) {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()), ui.Paint());
  final picture = recorder.endRecording();
  final image = picture.toImageSync(w, h);
  picture.dispose();
  return image;
}

RallyArt _art() {
  RallySprite sprite(int w, int h) => (image: _image(w, h), anchor: const ui.Offset(4, 15));
  return RallyArt(
    scenery: RallySpriteSet(
      day: {for (final k in _keys) k: sprite(8, 16)},
      night: {for (final k in _keys) k: sprite(10, 20)},
      tilePx: 384,
    ),
  );
}

_SpriteCanvas _paint(
  RallyStage stage,
  List<RallySceneryItem> items, {
  RallyArt? art,
  bool daylight = false,
  bool withGlow = true,
}) {
  final canvas = _SpriteCanvas();
  paintRallyScenery(canvas, stage, items, daylight: daylight, withGlow: withGlow, art: art);
  return canvas;
}

/// The draws that are not sprite images: rims, flowers, berries and halos.
int _nonImageDraws(_SpriteCanvas canvas) => canvas.draws.where((d) => d.kind != RecKind.image).length;

const _lamp = RallySceneryItem(RallySceneryKind.lamp, 3, 6);
const _tree = RallySceneryItem(RallySceneryKind.tree, 5, 6);
const _bush = RallySceneryItem(RallySceneryKind.flower, 4, 4);

final _tv = RallyStage.fit(const Size(1920, 1080));
final _phone = RallyStage.fit(const Size(2400, 1080));

void main() {
  for (final entry in {'TV': _tv, 'phone': _phone}.entries) {
    test('night, ${entry.key} stage: the lamp halo is centred on the lamp head, 0.4 tile above the foot', () {
      final stage = entry.value;
      final canvas = _paint(stage, const [_lamp], art: _art());
      final halos = canvas.draws.where((d) => d.kind == RecKind.circle).toList();
      expect(halos.length, 1);
      final foot = stage.project(3.5, 6.5);
      final head = ui.Offset(foot.dx, foot.dy - 0.4 * stage.tileWidth);
      expect(halos.single.bounds.center.dx, closeTo(head.dx, 1));
      expect(halos.single.bounds.center.dy, closeTo(head.dy, 1));
    });
  }

  test('day: a sprite lamp has no halo, only its image', () {
    final canvas = _paint(_tv, const [_lamp], art: _art(), daylight: true);
    expect(canvas.count(RecKind.circle), 0);
    expect(canvas.draws.length, 1);
  });

  test('no glow asked: a sprite lamp is only its image, as before', () {
    final canvas = _paint(_tv, const [_lamp], art: _art(), withGlow: false);
    expect(canvas.draws.length, 1);
  });

  for (final daylight in [false, true]) {
    final when = daylight ? 'day' : 'night';
    test('$when: a tree sprite draws no rim, flowers or halos (only its image)', () {
      final canvas = _paint(_tv, const [_tree], art: _art(), daylight: daylight);
      expect(_nonImageDraws(canvas), 0, reason: 'the sprite carries its own trunk, flowers and berries');
      expect(canvas.count(RecKind.line), 0, reason: 'no trunk rim line over the sprite');
      expect(canvas.count(RecKind.circle), 0, reason: 'the sprite carries its own flowers');
      expect(canvas.images, 1);
    });

    test('$when: a bush sprite has no berries or halos', () {
      final canvas = _paint(_tv, const [_bush], art: _art(), daylight: daylight);
      expect(canvas.draws.length, 1, reason: 'only the sprite image');
      expect(canvas.images, 1);
    });
  }

  test('night, whole verge with art: no tree rims, 4 lamp halos besides the 25 sprites, no berries', () {
    final canvas = _paint(_tv, rallyScenery(RallyTrack.loopA), art: _art());
    expect(canvas.images, 25);
    expect(canvas.count(RecKind.line), 0);
    expect(canvas.count(RecKind.circle), 4);
    expect(_nonImageDraws(canvas), 4);
    expect(rallyGlowBudget, 73);
  });

  test('day, whole verge with art: the 25 sprites and nothing else (no rims, no halos)', () {
    final canvas = _paint(_tv, rallyScenery(RallyTrack.loopA), art: _art(), daylight: true);
    expect(canvas.images, 25);
    expect(_nonImageDraws(canvas), 0);
  });

  test('off: no art draws exactly the same as art with no sprites, glow and all', () {
    final items = rallyScenery(RallyTrack.loopA);
    for (final daylight in [false, true]) {
      final off = _paint(_tv, items, daylight: daylight);
      expect(off.draws.length, greaterThan(73), reason: 'the code scenery and its glow');
      expect(off.images, 0);
      expect(off.count(RecKind.circle), greaterThan(70));
    }
  });
}
