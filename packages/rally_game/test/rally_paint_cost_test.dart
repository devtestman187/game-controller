import 'dart:math' as math;
import 'dart:ui' as ui;
import 'dart:ui' show Color, Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';
import 'package:toy_look/toy_look.dart';

import 'rally_paint_recorder.dart';

final _stage = RallyStage.fit(const Size(1920, 1080));

/// A canvas that also counts `drawImageRect` (the sprite draws) as draw calls.
class _SpriteCanvas extends RecordingCanvas {
  int sprites = 0;

  @override
  void drawImageRect(ui.Image image, ui.Rect src, ui.Rect dst, ui.Paint paint) {
    sprites++;
    draws.add(RecDraw(RecKind.image, dst, 0, ui.PaintingStyle.fill, false));
  }
}

/// A solid image of [w] x [h] made at once (no waiting).
ui.Image _image(int w, int h) {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()), ui.Paint());
  final picture = recorder.endRecording();
  final image = picture.toImageSync(w, h);
  picture.dispose();
  return image;
}

/// Fixture art with the 13 scenery keys, day and night (8x16 images, anchor (4, 15), 384 px per tile).
RallyArt _fixtureArt() {
  const keys = [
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
  RallySprite sprite() => (image: _image(8, 16), anchor: const ui.Offset(4, 15));
  return RallyArt(
    scenery: RallySpriteSet(
      day: {for (final k in keys) k: sprite()},
      night: {for (final k in keys) k: sprite()},
      tilePx: 384,
    ),
  );
}

/// A cars group with every key the sprite car draws (16 headings, 6 colours, 6 accessories, 4 key frames), day and night.
RallySpriteSet _fixtureCars() {
  Map<String, RallySprite> build() {
    final map = <String, RallySprite>{};
    for (var h = 0; h < 16; h++) {
      final hh = 'h${h.toString().padLeft(2, '0')}';
      final keys = [
        'shadow_$hh',
        for (final c in ['blue', 'orange', 'purple', 'teal', 'pink', 'yellow']) ...[
          'body_${c}_$hh',
          'acc_ears_${c}_$hh',
        ],
        for (final a in ['antenna', 'bow', 'cap', 'tuft', 'crown']) 'acc_${a}_$hh',
        for (var k = 0; k < 4; k++) 'key_${hh}_f$k',
      ];
      for (final key in keys) {
        map[key] = (image: _image(8, 16), anchor: const ui.Offset(4, 15));
      }
    }
    return map;
  }

  return RallySpriteSet(day: build(), night: build(), tilePx: 256);
}

/// An items group with the four sprite items and their shadows, day and night.
RallySpriteSet _fixtureItems() {
  Map<String, RallySprite> build() => {
    for (final key in ['bolt', 'shield', 'cone', 'rabbit']) ...{
      key: (image: _image(8, 16), anchor: const ui.Offset(4, 15)),
      'shadow_$key': (image: _image(8, 4), anchor: const ui.Offset(4, 2)),
    },
  };
  return RallySpriteSet(day: build(), night: build(), tilePx: 256);
}

/// Eight cars spread over the loop, every heading, every accessory, some drifting.
List<RallyCarView> _cars() => [
  for (var i = 0; i < 8; i++)
    RallyCarView(
      id: 'c$i',
      x: 3.5 + i,
      y: 2.5 + (i % 3),
      heading: i * math.pi / 4,
      speed: 3,
      driftTier: i % 3,
      boostRemaining: 0,
      progress: i.toDouble(),
      lap: 0,
      kind: i.isOdd ? SlotKind.cpu : SlotKind.phone,
    ),
];

RecordingCanvas _frame(RallyDetail detail) {
  final canvas = RecordingCanvas();
  final cars = _cars();
  paintRallyTrack(canvas, _stage, RallyTrack.loopA, cars: cars, detail: detail, time: 1.5);
  paintRallyScenery(canvas, _stage, rallyScenery(RallyTrack.loopA), detail: detail, time: 1.5);
  for (var i = 0; i < cars.length; i++) {
    final look = RallyCarLook(
      body: Color(0xFF3060E0 + i * 0x101010),
      accessory: ToyAccessory.values[i % ToyAccessory.values.length],
      cpu: i.isOdd,
    );
    paintRallyCar(canvas, _stage, cars[i], look, detail: detail, time: 1.5);
  }
  return canvas;
}

void main() {
  test('a whole frame (track, scenery, 8 cars) stays within the 400 path budget', () {
    final normal = _frame(RallyDetail.normal);
    // ignore: avoid_print
    print('paint cost normal: ${normal.paths} paths, ${normal.draws.length} draw calls');
    expect(normal.paths, lessThanOrEqualTo(400));
    expect(normal.draws.length, lessThanOrEqualTo(400));
  });

  test('the real board painter (track, skids, scenery, 8 cars, CPU badges) stays within 400 paths', () {
    final cars = _cars();
    final view = RallyView(track: RallyTrack.loopA, time: 1.5, cars: cars);
    final painter = RallyBoardPainter(
      view: view,
      looks: {
        for (var i = 0; i < cars.length; i++)
          cars[i].id: RallyCarLook(
            body: Color(0xFF3060E0 + i * 0x101010),
            accessory: ToyAccessory.values[i % ToyAccessory.values.length],
            cpu: i.isOdd,
          ),
      },
      skids: [for (var i = 0; i < rallyMaxSkids; i++) RallySkid(3.5 + i * 0.05, 2.5, 0.3)],
    );
    final canvas = RecordingCanvas();
    painter.paint(canvas, const Size(1920, 1080));
    // ignore: avoid_print
    print('board painter normal: ${canvas.paths} paths, ${canvas.draws.length} draw calls');
    expect(canvas.paths, lessThanOrEqualTo(400));
  });

  test('the new look (fixture art: ground, track, sprite scenery, 8 cars, skids) stays within 400 paths and draws', () {
    final cars = _cars();
    final view = RallyView(track: RallyTrack.loopA, time: 1.5, cars: cars);
    final looks = {for (final c in cars) c.id: RallyCarLook(body: Color(0xFF3060E0 + cars.indexOf(c) * 0x101010))};
    final skids = [for (var i = 0; i < rallyMaxSkids; i++) RallySkid(3.5 + i * 0.05, 2.5, 0.3)];
    final art = _fixtureArt();
    addTearDown(art.scenery.dispose);
    for (final daylight in [false, true]) {
      final canvas = _SpriteCanvas();
      RallyBoardPainter(
        view: view,
        looks: looks,
        skids: skids,
        daylight: daylight,
        art: art,
      ).paint(canvas, const Size(1920, 1080));
      // ignore: avoid_print
      print(
        'paint cost new look ${daylight ? 'day' : 'night'}: ${canvas.paths} paths, ${canvas.draws.length} draw calls, '
        '${canvas.sprites} sprites',
      );
      expect(canvas.sprites, greaterThan(0), reason: 'the new look draws the scenery from sprites');
      expect(canvas.paths, lessThanOrEqualTo(400));
      expect(canvas.draws.length, lessThanOrEqualTo(400));
    }
  });

  test('the new look with sprite cars (fixture art with a cars group) stays within 400 paths and draws', () {
    final cars = _cars();
    final view = RallyView(track: RallyTrack.loopA, time: 1.5, cars: cars);
    final looks = {
      for (final c in cars)
        c.id: RallyCarLook(
          body: Color(0xFF3060E0 + cars.indexOf(c) * 0x101010),
          colourSlot: cars.indexOf(c) % 6 + 1,
          accessory: ToyAccessory.values[cars.indexOf(c) % ToyAccessory.values.length],
          cpu: c.kind == SlotKind.cpu,
        ),
    };
    final skids = [for (var i = 0; i < rallyMaxSkids; i++) RallySkid(3.5 + i * 0.05, 2.5, 0.3)];
    final scenery = _fixtureArt();
    final carSet = _fixtureCars();
    final art = RallyArt(scenery: scenery.scenery, cars: carSet);
    addTearDown(art.dispose);
    for (final daylight in [false, true]) {
      final canvas = _SpriteCanvas();
      RallyBoardPainter(
        view: view,
        looks: looks,
        skids: skids,
        daylight: daylight,
        art: art,
        headingHold: <String, int>{},
      ).paint(canvas, const Size(1920, 1080));
      // ignore: avoid_print
      print(
        'paint cost new look + cars ${daylight ? 'day' : 'night'}: ${canvas.paths} paths, '
        '${canvas.draws.length} draw calls, ${canvas.sprites} sprites',
      );
      expect(canvas.sprites, greaterThan(24 + 8 * 3), reason: 'scenery sprites plus 8 cars of shadow, body, accessory');
      expect(canvas.paths, lessThanOrEqualTo(400));
      expect(canvas.draws.length, lessThanOrEqualTo(400));
    }
  });

  test('the new look with sprite cars and sprite items (fixture art) stays within 400 paths and draws', () {
    final cars = _cars();
    final view = RallyView(
      track: RallyTrack.loopA,
      time: 1.5,
      cars: cars,
      rabbitWarningRemaining: 1,
      rabbitActive: true,
    );
    final looks = {
      for (final c in cars)
        c.id: RallyCarLook(
          body: Color(0xFF3060E0 + cars.indexOf(c) * 0x101010),
          colourSlot: cars.indexOf(c) % 6 + 1,
          accessory: ToyAccessory.values[cars.indexOf(c) % ToyAccessory.values.length],
          cpu: c.kind == SlotKind.cpu,
        ),
    };
    final skids = [for (var i = 0; i < rallyMaxSkids; i++) RallySkid(3.5 + i * 0.05, 2.5, 0.3)];
    final scenery = _fixtureArt();
    final art = RallyArt(scenery: scenery.scenery, cars: _fixtureCars(), items: _fixtureItems());
    addTearDown(art.dispose);
    for (final daylight in [false, true]) {
      final canvas = _SpriteCanvas();
      RallyBoardPainter(
        view: view,
        looks: looks,
        skids: skids,
        daylight: daylight,
        art: art,
        headingHold: <String, int>{},
      ).paint(canvas, const Size(1920, 1080));
      // ignore: avoid_print
      print(
        'paint cost new look + cars + items ${daylight ? 'day' : 'night'}: ${canvas.paths} paths, '
        '${canvas.draws.length} draw calls, ${canvas.sprites} sprites',
      );
      expect(canvas.sprites, greaterThan(24 + 8 * 3 + 2), reason: 'scenery, 8 cars and the items from sprites');
      expect(canvas.paths, lessThanOrEqualTo(400));
      expect(canvas.draws.length, lessThanOrEqualTo(400));
    }
  });

  test('the board with every item, the rabbit and its warning, and 8 cars stays within 400 paths', () {
    final cars = _cars();
    final view = RallyView(
      track: RallyTrack.loopA,
      time: 1.5,
      cars: cars,
      rabbitWarningRemaining: 1,
      rabbitActive: true,
    );
    final looks = {for (final c in cars) c.id: RallyCarLook(body: Color(0xFF3060E0 + cars.indexOf(c) * 0x101010))};
    final canvas = RecordingCanvas();
    RallyBoardPainter(view: view, looks: looks).paint(canvas, const Size(1920, 1080));
    // ignore: avoid_print
    print('paint cost with items: ${canvas.paths} paths');
    expect(canvas.paths, lessThanOrEqualTo(400));
    final items = RecordingCanvas();
    paintRallyItems(items, _stage, view, time: 1.5);
    expect(items.paths, greaterThan(0));
  });

  test('the items alone cost fewer paths at low detail than at normal', () {
    final view = RallyView(
      track: RallyTrack.loopA,
      time: 1.5,
      cars: const [],
      rabbitWarningRemaining: 1,
      rabbitActive: true,
    );
    final normal = RecordingCanvas();
    final low = RecordingCanvas();
    paintRallyItems(normal, _stage, view, time: 1.5);
    paintRallyItems(low, _stage, view, detail: RallyDetail.low, time: 1.5);
    // ignore: avoid_print
    print('items normal: ${normal.paths} paths, low: ${low.paths} paths');
    expect(low.paths, lessThan(normal.paths));
  });

  test('one car costs a known number of paths at each detail level', () {
    for (final detail in RallyDetail.values) {
      final canvas = RecordingCanvas();
      paintRallyCar(canvas, _stage, _cars()[1], const RallyCarLook(body: Color(0xFF3060E0)), detail: detail);
      // ignore: avoid_print
      print('one car ${detail.name}: ${canvas.paths} paths, ${canvas.draws.length} draw calls');
      expect(canvas.paths, lessThanOrEqualTo(detail == RallyDetail.normal ? 20 : 9));
    }
  });

  test('a whole frame at low detail costs less than at normal', () {
    final normal = _frame(RallyDetail.normal);
    final low = _frame(RallyDetail.low);
    // ignore: avoid_print
    print('paint cost low: ${low.paths} paths, ${low.draws.length} draw calls');
    expect(low.paths, lessThan(normal.paths));
    expect(low.draws.length, lessThan(normal.draws.length));
  });
}
