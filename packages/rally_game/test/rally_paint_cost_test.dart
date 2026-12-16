import 'dart:math' as math;
import 'dart:ui' as ui;
import 'dart:ui' show Color, Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';
import 'package:toy_look/toy_look.dart';

import 'rally_paint_recorder.dart';

final _stage = RallyStage.fit(const Size(1920, 1080));

/// A canvas that also counts `drawImageRect` (the cached clay pictures) as draw calls.
class _ImageCanvas extends RecordingCanvas {
  int images = 0;

  @override
  void drawImageRect(ui.Image image, ui.Rect src, ui.Rect dst, ui.Paint paint) {
    images++;
    draws.add(RecDraw(RecKind.image, dst, 0, ui.PaintingStyle.fill, false));
  }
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

  test(
    'the clay board with every item, the rabbit and its warning, 8 cars and skids stays within 400 paths and draws',
    () {
      // Replaces the sprite-path cases: the clay frame in rally_clay_board_test has no rabbit, so this one adds it.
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
            accessory: ToyAccessory.values[cars.indexOf(c) % ToyAccessory.values.length],
            cpu: c.kind == SlotKind.cpu,
          ),
      };
      final skids = [for (var i = 0; i < rallyMaxSkids; i++) RallySkid(3.5 + i * 0.05, 2.5, 0.3)];
      for (final daylight in [false, true]) {
        final kit = RallyClayKit();
        addTearDown(kit.dispose);
        final canvas = _ImageCanvas();
        RallyBoardPainter(
          view: view,
          looks: looks,
          skids: skids,
          daylight: daylight,
          clay: true,
          clayKit: kit,
        ).paint(canvas, const Size(1920, 1080));
        // ignore: avoid_print
        print(
          'paint cost clay ${daylight ? 'day' : 'night'}: ${canvas.paths} paths, ${canvas.draws.length} draw calls, '
          '${canvas.images} images',
        );
        expect(canvas.images, greaterThan(0), reason: 'the ground and the scenery are cached pictures');
        expect(canvas.paths, lessThanOrEqualTo(400));
        expect(canvas.draws.length, lessThanOrEqualTo(400));
      }
    },
  );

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
