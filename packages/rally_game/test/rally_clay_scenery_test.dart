import 'dart:math' as math;
import 'dart:ui' show Canvas, Image, Offset, Paint, Rect, Size;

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

  test('the roadside critter of variant 1 keeps today\'s drawing under the clay cache (no sprite key)', () {
    final clay = RallyClayScenery();
    addTearDown(clay.dispose);
    const other = [RallySceneryItem(RallySceneryKind.critter, 5, 5, variant: 1)];
    final canvas = _Rec();
    paintRallyScenery(canvas, stage, other, daylight: true, clay: clay);
    expect(clay.buildCount, 0);
    expect(canvas.images, isEmpty);
    expect(canvas.draws, isNotEmpty);
  });

  group('S3b lamp, hen and fox', () {
    const lamp = RallySceneryItem(RallySceneryKind.lamp, 3, 6);
    const hen = RallySceneryItem(RallySceneryKind.critter, 5, 5);
    const fox = RallySceneryItem(RallySceneryKind.critter, 10, 11, variant: 2);
    final track = RallyTrack.loopA;
    final all = rallyScenery(track);

    _Rec paint(
      List<RallySceneryItem> items, {
      required RallyClayScenery clay,
      double time = 0,
      bool daylight = true,
      RallyDetail detail = RallyDetail.normal,
      bool withGlow = false,
    }) {
      final c = _Rec();
      paintRallyScenery(
        c,
        stage,
        items,
        time: time,
        daylight: daylight,
        detail: detail,
        withGlow: withGlow,
        clay: clay,
      );
      return c;
    }

    test('lamp, hen and fox are each one cached clay picture, built once, nothing else drawn by day', () {
      final clay = RallyClayScenery();
      addTearDown(clay.dispose);
      for (var i = 0; i < 4; i++) {
        final c = paint(const [lamp, hen, fox], clay: clay, time: i * 0.3);
        expect(c.images.length, 3);
        expect(c.draws.length, 3, reason: 'a picture each: no code lamp pool, no code critter');
      }
      expect(clay.buildCount, 3);
      expect(clay.liveCount, 3);
    });

    test('the pictures rebuild and dispose with the light', () {
      final clay = RallyClayScenery();
      addTearDown(clay.dispose);
      paint(const [lamp, hen, fox], clay: clay);
      final old = [
        for (final k in ['lamp', 'hen', 'fox']) clay.imageFor(k, daylight: true, unit: stage.unit)!,
      ];
      paint(const [lamp, hen, fox], clay: clay, daylight: false);
      expect(old.every((i) => i.debugDisposed), isTrue);
      expect(clay.buildCount, 6);
    });

    test('the lamp stands on its tile with its head 0.4 tile above the foot, and nothing is wider than a tile', () {
      final clay = RallyClayScenery();
      addTearDown(clay.dispose);
      final c = paint(const [lamp], clay: clay);
      final foot = stage.project(3.5, 6.5);
      final dst = c.images.single.dst;
      expect(dst.top, lessThan(foot.dy - 0.4 * stage.tileWidth), reason: 'the head is above the 0.4 tile mark');
      expect(dst.bottom, greaterThanOrEqualTo(foot.dy));
      expect(dst.left, lessThan(foot.dx));
      expect(dst.right, greaterThan(foot.dx));
      expect(dst.width, lessThan(stage.tileWidth));
      expect(dst.height, lessThan(2 * stage.tileWidth));
    });

    test('hop moves the cached image by the hop height and builds nothing new', () {
      final clay = RallyClayScenery();
      addTearDown(clay.dispose);
      // The hen's seed is tx * 31 + ty * 7 + variant = 190; the hop is |sin(2 pi t / 1.4 + seed)| * 0.12 tile.
      double hopAt(double t) => (math.sin(2 * math.pi * t / 1.4 + 190)).abs() * 0.12;
      final rest = paint(const [hen], clay: clay).images.single.dst;
      for (final t in [0.2, 0.5, 0.9]) {
        final dst = paint(const [hen], clay: clay, time: t).images.single.dst;
        final lift = stage.project(5.5, 5.5).dy - stage.project(5.5, 5.5, hopAt(t)).dy;
        final liftRest = stage.project(5.5, 5.5).dy - stage.project(5.5, 5.5, hopAt(0)).dy;
        expect(rest.top - dst.top, closeTo(lift - liftRest, 1e-6), reason: 't=$t');
        expect(dst.left, closeTo(rest.left, 1e-9));
        expect(dst.size, rest.size);
      }
      expect(clay.buildCount, 1);
    });

    test('calm keeps the hen and fox still: the same time gives the same draw, and the hop still moves with time', () {
      final clay = RallyClayScenery();
      addTearDown(clay.dispose);
      String sig(double t) => paint(const [hen, fox], clay: clay, time: t).images.map((i) => i.dst.toString()).join();
      expect(sig(0), sig(0));
      expect(sig(1.1), sig(1.1));
      expect(sig(0.2), isNot(sig(0.6)));
    });

    test('no critters at low detail, even with the clay pictures', () {
      final clay = RallyClayScenery();
      addTearDown(clay.dispose);
      final c = paint(const [lamp, hen, fox], clay: clay, detail: RallyDetail.low);
      expect(c.images.length, 1);
      expect(c.draws.length, 1);
    });

    test('draw budget under clay: at most 70 at normal and 30 at low (the whole authored verge)', () {
      final clay = RallyClayScenery();
      addTearDown(clay.dispose);
      for (final daylight in [true, false]) {
        final normal = paint(all, clay: clay, daylight: daylight);
        expect(normal.draws.length, 25, reason: 'one picture per item');
        final low = paint(all, clay: clay, daylight: daylight, detail: RallyDetail.low);
        expect(low.draws.length, 17, reason: '3 lamps, 7 trees, 7 bushes');
        expect(low.draws.length, lessThanOrEqualTo(30));
      }
    });

    test('with glow at night the layer stays within 70, and its extras are the 4 lamp halos', () {
      final clay = RallyClayScenery();
      addTearDown(clay.dispose);
      final c = paint(all, clay: clay, daylight: false, withGlow: true);
      expect(c.draws.length, lessThanOrEqualTo(70));
      expect(c.draws.length - c.images.length, 4);
      final day = paint(all, clay: clay, withGlow: true);
      expect(day.draws.length - day.images.length, 0);
    });

    test('the glow layer is unchanged by the clay look: exactly 73 draws', () {
      final glow = _Rec();
      paintRallySceneryGlow(glow, stage, all);
      expect(rallyGlowBudget, 73);
      expect(glow.draws.length, 73);
      final low = _Rec();
      paintRallySceneryGlow(low, stage, all, detail: RallyDetail.low);
      expect(low.draws, isEmpty);
    });
  });
}

/// A canvas that records draw calls by name and keeps every image draw's destination rectangle.
class _Rec implements Canvas {
  final draws = <String>[];
  final images = <({Image image, Rect dst})>[];

  Offset _shift = Offset.zero;
  final _saved = <Offset>[];

  @override
  void save() => _saved.add(_shift);

  @override
  void restore() => _shift = _saved.removeLast();

  @override
  void translate(double dx, double dy) => _shift += Offset(dx, dy);

  @override
  void drawImageRect(Image image, Rect src, Rect dst, Paint paint) {
    draws.add('drawImageRect');
    images.add((image: image, dst: dst.shift(_shift)));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    final name = invocation.memberName.toString();
    if (name.contains('draw')) draws.add(name);
    return null;
  }
}
