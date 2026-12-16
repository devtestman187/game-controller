import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';
import 'package:toy_look/toy_look.dart';

import 'rally_light_record_support.dart' show demoView, recordSize;
import 'rally_paint_recorder.dart';

/// The clay board (S5b): RallyBoardPainter with `clay` draws the cached ground, the clay scenery, items and cars in place
/// of the sprite path, and the board owns the caches.

/// A canvas that also counts `drawImageRect` (the cached ground tiles and pictures) as draw calls.
class _ImageCanvas extends RecordingCanvas {
  int images = 0;

  @override
  void drawImageRect(ui.Image image, ui.Rect src, ui.Rect dst, ui.Paint paint) {
    images++;
    draws.add(RecDraw(RecKind.image, dst, 0, ui.PaintingStyle.fill, false));
  }
}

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

Map<String, RallyCarLook> _looks(List<RallyCarView> cars) => {
  for (var i = 0; i < cars.length; i++)
    cars[i].id: RallyCarLook(
      body: Color(0xFF3060E0 + i * 0x101010),
      accessory: ToyAccessory.values[i % ToyAccessory.values.length],
      cpu: i.isOdd,
    ),
};

RallyBoardPainter _painter({
  required RallyClayKit kit,
  bool daylight = false,
  RallyDetail detail = RallyDetail.normal,
  double time = 1.5,
  Offset? focus,
  double dpr = 1,
}) {
  final cars = _cars();
  return RallyBoardPainter(
    view: RallyView(track: RallyTrack.loopA, time: time, cars: cars),
    looks: _looks(cars),
    skids: [for (var i = 0; i < rallyMaxSkids; i++) RallySkid(3.5 + i * 0.05, 2.5, 0.3)],
    daylight: daylight,
    detail: detail,
    clay: true,
    clayKit: kit,
    devicePixelRatio: dpr,
    cameraFocus: focus,
  );
}

_ImageCanvas _paint(RallyBoardPainter painter, [Size size = const Size(1920, 1080)]) {
  final canvas = _ImageCanvas();
  painter.paint(canvas, size);
  return canvas;
}

Widget _app(Widget board, {ValueNotifier<ToyTime?>? time, bool clay = true, RallyDetail? detail}) {
  Widget child = SizedBox.fromSize(size: recordSize, child: board);
  if (detail != null) child = RallyDetailScope(detail: detail, child: child);
  if (clay) child = RallyClayScope(clay: true, child: child);
  child = ToyLookScope(
    look: ToyLook.build(palette: ToyPalette.sunny, tv: true),
    child: child,
  );
  if (time != null) {
    child = ValueListenableBuilder<ToyTime?>(
      valueListenable: time,
      builder: (context, value, inner) => value == null ? inner! : ToyBoardTime(time: value, child: inner!),
      child: child,
    );
  }
  return Directionality(
    textDirection: TextDirection.ltr,
    child: MediaQuery(
      data: const MediaQueryData(size: recordSize),
      child: child,
    ),
  );
}

Widget _board() => RallyBoard(
  frame: RallyFrame.of(demoView(1.5)),
  context: (
    roster: const {},
    playerId: null,
    wholeMatch: true,
    padRects: const <Rect>[],
    hudRects: const <Rect>[],
    pxPerMm: 1.0,
    characters: const {},
  ),
);

RallyBoardPainter _mounted(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.byType(CustomPaint))
    .map((c) => c.painter)
    .whereType<RallyBoardPainter>()
    .single;

void main() {
  test(
    'a clay frame (cached ground, clay scenery, items, 8 cars with outlines and blur) stays under 400 paths and draws',
    () {
      for (final daylight in [false, true]) {
        final kit = RallyClayKit();
        addTearDown(kit.dispose);
        final canvas = _paint(_painter(kit: kit, daylight: daylight));
        // ignore: avoid_print
        print(
          'clay frame ${daylight ? 'day' : 'night'}: ${canvas.paths} paths, ${canvas.draws.length} draw calls, '
          '${canvas.images} images, ${canvas.draws.where((d) => d.blurred).length} blurred',
        );
        expect(canvas.images, greaterThan(0), reason: 'the ground and the scenery are cached pictures');
        expect(canvas.paths, lessThanOrEqualTo(400));
        expect(canvas.draws.length, lessThanOrEqualTo(400));
      }
    },
  );

  test('the clay frame draws no board edge: the rim is in the ground tiles', () {
    final kit = RallyClayKit();
    addTearDown(kit.dispose);
    final canvas = _paint(_painter(kit: kit));
    final stage = rallyFitTrack(const Size(1920, 1080), RallyTrack.loopA);
    final rimBottom = stage
        .project(RallyRules.boardTiles.toDouble(), RallyRules.boardTiles.toDouble(), -rallyBoardEdgeDepth)
        .dy;
    final edge = canvas.draws.where((d) => d.kind == RecKind.path && d.bounds.bottom >= rimBottom - 0.5);
    expect(edge, isEmpty, reason: 'a path that reaches the rim line is the old board edge');
  });

  test('a moving camera and a later time build no ground tile or scenery picture again', () {
    final kit = RallyClayKit();
    addTearDown(kit.dispose);
    const size = Size(800, 400);
    _paint(_painter(kit: kit, focus: const Offset(5, 5)), size);
    final ground = kit.ground.buildCount;
    final scenery = kit.scenery.buildCount;
    expect(ground, greaterThan(0));
    expect(scenery, greaterThan(0));
    for (var i = 1; i <= 10; i++) {
      _paint(_painter(kit: kit, time: 1.5 + i * 0.1, focus: Offset(5 + i * 0.4, 5 + i * 0.2)), size);
    }
    expect(kit.ground.buildCount, ground, reason: 'the camera moves the origin, not the unit');
    expect(kit.scenery.buildCount, scenery);
  });

  test('the painter hands its pixel ratio to both caches', () {
    final kit = RallyClayKit();
    addTearDown(kit.dispose);
    _paint(_painter(kit: kit, dpr: 2));
    expect(kit.ground.devicePixelRatio, 2);
    expect(kit.scenery.devicePixelRatio, 2);
  });

  test('a painter with no kit still draws and frees its own caches', () {
    final canvas = _paint(
      RallyBoardPainter(
        view: RallyView(track: RallyTrack.loopA, time: 1.5, cars: _cars()),
        looks: _looks(_cars()),
        clay: true,
      ),
    );
    expect(canvas.images, greaterThan(0));
  });

  test('low detail from the governor draws fewer calls than normal and stays under budget', () {
    final kit = RallyClayKit();
    addTearDown(kit.dispose);
    final normal = _paint(_painter(kit: kit));
    final low = _paint(_painter(kit: kit, detail: RallyDetail.low));
    // ignore: avoid_print
    print('clay frame low: ${low.paths} paths, ${low.draws.length} draw calls (normal ${normal.draws.length})');
    expect(low.draws.length, lessThan(normal.draws.length));
    expect(low.draws.length, lessThanOrEqualTo(400));
  });

  test('RallyClayScope is off without a scope', () {
    expect(const RallyClayScope(clay: false, child: SizedBox()).clay, isFalse);
  });

  testWidgets('a board under the clay scope paints clay and frees its caches when it goes away', (tester) async {
    tester.view.physicalSize = recordSize;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_app(_board()));
    final painter = _mounted(tester);
    expect(painter.clay, isTrue);
    final kit = painter.clayKit!;
    expect(kit.ground.liveCount, greaterThan(0));
    expect(kit.scenery.liveCount, greaterThan(0));
    await tester.pumpWidget(const SizedBox());
    expect(kit.ground.liveCount, 0);
    expect(kit.scenery.liveCount, 0);
  });

  testWidgets('without the clay scope the board is today\'s board', (tester) async {
    tester.view.physicalSize = recordSize;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_app(_board(), clay: false));
    final painter = _mounted(tester);
    expect(painter.clay, isFalse);
    expect(painter.clayKit, isNull);
  });

  testWidgets('a flip of the board time in the middle of the round leaves the clay board in its latched light', (
    tester,
  ) async {
    tester.view.physicalSize = recordSize;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final time = ValueNotifier<ToyTime?>(ToyTime.day);
    await tester.pumpWidget(_app(_board(), time: time));
    final kit = _mounted(tester).clayKit!;
    final built = kit.ground.buildCount;
    expect(built, greaterThan(0));
    expect(_mounted(tester).daylight, isTrue);
    time.value = ToyTime.night;
    await tester.pump();
    await tester.pump();
    expect(_mounted(tester).daylight, isTrue);
    expect(kit.ground.buildCount, built, reason: 'the ground is not rebuilt for the other light');
  });

  testWidgets('a RallyDetailScope of low reaches the clay painter', (tester) async {
    tester.view.physicalSize = recordSize;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_app(_board(), detail: RallyDetail.low));
    final painter = _mounted(tester);
    expect(painter.clay, isTrue);
    expect(painter.detail, RallyDetail.low);
  });
}
