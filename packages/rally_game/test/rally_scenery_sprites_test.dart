import 'dart:ui' as ui;

import 'package:flutter/painting.dart' show Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';

import 'rally_light_record_support.dart' show demoLooks, demoView;
import 'rally_paint_recorder.dart';

/// A.3 of the Rally restyle: with the new look on (a [RallyArt] is present) the scenery is drawn from the City prop
/// sprites. Expected values are literals from the plan (the keys, the alternation, the scale of one tile width per art
/// tilePx), never taken from running the code under test.

/// A canvas that also records `drawImageRect`: its box is the destination rectangle.
class _SpriteCanvas extends RecordingCanvas {
  final images = <({ui.Image image, ui.Rect dst})>[];

  @override
  void drawImageRect(ui.Image image, ui.Rect src, ui.Rect dst, ui.Paint paint) {
    images.add((image: image, dst: dst));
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

/// A solid image of [w] x [h] made at once (no waiting).
ui.Image _image(int w, int h) {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()), ui.Paint());
  final picture = recorder.endRecording();
  final image = picture.toImageSync(w, h);
  picture.dispose();
  return image;
}

/// Art with the 13 keys; the day images are 8x16 and the night ones 10x20, all with the anchor (4, 15). [without] leaves
/// keys out.
RallyArt _art({Set<String> without = const {}}) {
  RallySprite sprite(int w, int h) => (image: _image(w, h), anchor: const ui.Offset(4, 15));
  return RallyArt(
    scenery: RallySpriteSet(
      day: {
        for (final k in _keys)
          if (!without.contains(k)) k: sprite(8, 16),
      },
      night: {
        for (final k in _keys)
          if (!without.contains(k)) k: sprite(10, 20),
      },
      tilePx: 384,
    ),
  );
}

final _stage = RallyStage.fit(const Size(1920, 1080));
final _items = rallyScenery(RallyTrack.loopA);

_SpriteCanvas _paint({
  RallyArt? art,
  List<RallySceneryItem>? items,
  RallyDetail detail = RallyDetail.normal,
  bool daylight = false,
  bool withGlow = false,
  double? minSum,
  double? maxSum,
}) {
  final canvas = _SpriteCanvas();
  paintRallyScenery(
    canvas,
    _stage,
    items ?? _items,
    detail: detail,
    daylight: daylight,
    withGlow: withGlow,
    minSum: minSum,
    maxSum: maxSum,
    art: art,
  );
  return canvas;
}

List<String> _sigs(RecordingCanvas c) => [for (final d in c.draws) d.signature];

void main() {
  test('the authored verge has 25 items and every one maps to a key or to the code critter', () {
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

  test('a critter of variant 1 has no sprite and keeps the code critter', () {
    const one = RallySceneryItem(RallySceneryKind.critter, 5, 5, variant: 1);
    expect(rallySceneryKeys(const [one]), [null]);
    final art = _paint(art: _art(), items: const [one]);
    expect(art.images, isEmpty);
    expect(_sigs(art), _sigs(_paint(items: const [one])));
    expect(art.draws, isNotEmpty);
  });

  for (final daylight in [true, false]) {
    test(
      '${daylight ? 'day' : 'night'}: a sprite stands with its anchor on the ground point, a tile width = tilePx',
      () {
        const lamp = RallySceneryItem(RallySceneryKind.lamp, 3, 6);
        final canvas = _paint(art: _art(), items: const [lamp], daylight: daylight);
        expect(canvas.images.length, 1);
        final foot = _stage.project(3.5, 6.5);
        final k = _stage.tileWidth / 384;
        final w = daylight ? 8 : 10;
        final h = daylight ? 16 : 20;
        final dst = canvas.images.single.dst;
        expect(canvas.images.single.image.width, w, reason: 'the day set or the night set');
        expect(dst.left, closeTo(foot.dx - 4 * k, 1e-6));
        expect(dst.top, closeTo(foot.dy - 15 * k, 1e-6));
        expect(dst.width, closeTo(w * k, 1e-6));
        expect(dst.height, closeTo(h * k, 1e-6));
        expect(canvas.draws.length, 1, reason: 'only the sprite: no code lamp, no glow pool');
      },
    );
  }

  test('normal detail draws one sprite per item, 25 in all, and no code shapes', () {
    final canvas = _paint(art: _art());
    expect(canvas.images.length, 25);
    expect(canvas.draws.length, 25);
  });

  test('low detail: only lowDetail items, and no critters (no hen, no fox)', () {
    final canvas = _paint(art: _art(), detail: RallyDetail.low);
    final expected = _items.where((i) => i.lowDetail && i.kind != RallySceneryKind.critter).length;
    expect(expected, 17, reason: '3 lamps, 7 trees, 7 bushes (the infield additions are left out)');
    expect(canvas.images.length, expected);
    expect(canvas.draws.length, expected);
  });

  test('draw order with cars is unchanged: a split at a depth paints every item once, in the same order', () {
    final art = _art();
    final whole = _paint(art: art).images.map((e) => e.dst).toList();
    for (final cut in [6.0, 9.5, 12.0, 14.0]) {
      final front = _paint(art: art, maxSum: cut).images.map((e) => e.dst);
      final back = _paint(art: art, minSum: cut).images.map((e) => e.dst);
      expect([...front, ...back], whole, reason: 'cut at $cut');
    }
    // Back to front by tx + ty, then tx, then kind.
    final order = rallySceneryOrder(_items);
    final keys = rallySceneryKeys(_items);
    final first = order.first;
    final firstKey = keys[_items.indexOf(first)]!;
    expect(firstKey, isNotEmpty);
    final foot = _stage.project(first.tx + 0.5, first.ty + 0.5);
    expect(whole.first.left, closeTo(foot.dx - 4 * (_stage.tileWidth / 384), 1e-6));
    for (var i = 1; i < whole.length; i++) {
      final a = order[i - 1];
      final b = order[i];
      expect(a.sum <= b.sum, isTrue);
    }
  });

  test('glow caps hold with art on: the budget is 73 and the sprites draw fewer (B4: the sprites carry their own)', () {
    final art = _art();
    final withArt = _paint(art: art, withGlow: true);
    final glowOnly = _SpriteCanvas();
    paintRallySceneryGlow(glowOnly, _stage, _items);
    final nonImage = withArt.draws.length - withArt.images.length;
    expect(rallyGlowBudget, 73);
    expect(glowOnly.draws.length, 73);
    // Night: the sprites draw no tree rims (their trunks are in the art), so only the 4 lamp halos. Day: none.
    expect(nonImage, 4);
    final day = _paint(art: art, withGlow: true, daylight: true);
    expect(day.draws.length - day.images.length, 0);
  });

  test('an item whose key is missing falls back to the code drawing, the rest stay sprites', () {
    final canvas = _paint(art: _art(without: {'lamp'}));
    expect(canvas.images.length, 21);
    final code = _paint(items: _items.where((i) => i.kind == RallySceneryKind.lamp).toList());
    expect(code.draws, isNotEmpty);
    expect(canvas.draws.length, 21 + code.draws.length);
  });

  test('art with no sprites at all draws exactly today\'s scenery, as does no art', () {
    final today = _sigs(_paint(withGlow: true));
    expect(_sigs(_paint(art: _art(without: _keys.toSet()), withGlow: true)), today);
    final todayDay = _sigs(_paint(withGlow: true, daylight: true));
    expect(_sigs(_paint(art: _art(without: _keys.toSet()), withGlow: true, daylight: true)), todayDay);
  });

  group('the board', () {
    const size = Size(1920, 1080);

    _SpriteCanvas board(RallyArt? art, {required bool daylight}) {
      final canvas = _SpriteCanvas();
      RallyBoardPainter(view: demoView(1.5), looks: demoLooks(), daylight: daylight, art: art).paint(canvas, size);
      return canvas;
    }

    for (final daylight in [true, false]) {
      test('${daylight ? 'day' : 'night'}: the code tree shadows are skipped with art and painted without', () {
        final shadow = rallyTreeShadowColor(daylight: daylight).toARGB32();
        int shadows(RecordingCanvas c) => c.draws.where((d) => d.kind == RecKind.path && d.color == shadow).length;
        // The shadow color is also the cars' and items' ground shade, so count the difference: one path, the trees'.
        final off = shadows(board(null, daylight: daylight));
        expect(off, greaterThan(0));
        final withArt = board(_art(), daylight: daylight);
        expect(shadows(withArt), off - 1);
        expect(withArt.images.where((e) => e.dst.width > 0).length, greaterThanOrEqualTo(25));
      });
    }

    test('with no art the board has no sprite draws', () {
      expect(board(null, daylight: false).images, isEmpty);
    });
  });
}
