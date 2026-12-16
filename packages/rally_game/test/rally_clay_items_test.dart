import 'dart:math' as math;
import 'dart:ui' show Canvas, Color, Image, Offset, Paint, PaintingStyle, Path, Rect, Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';
import 'package:toy_look/toy_look.dart';

// S4: the clay items (bolt, shield, cone, rabbit as cached pictures; pad, puddle and warning stripe live and flat).
// Budgets are the slice's design: per item at normal detail (low in brackets): bolt 2 (1) = shadow oval + picture,
// shield 2 (1), cone 1 (1), rabbit 2 (1), pad 4-5 (2) = ink outline, 2-3 visible faces... see _padPaths, puddle 3 (1),
// warning stripe 2 (1).

class _Draw {
  _Draw(this.kind, this.color, this.style);
  final String kind;
  final Color color;
  final PaintingStyle style;
}

/// Records every draw with its color, and each picture draw with its box.
class _Cv implements Canvas {
  final draws = <_Draw>[];
  final images = <({Image image, Rect dst})>[];
  Offset _shift = Offset.zero;
  final _saved = <Offset>[];

  int count(String kind) => draws.where((d) => d.kind == kind).length;

  List<_Draw> get fills => [
    for (final d in draws)
      if (d.kind == 'path' && d.style == PaintingStyle.fill) d,
  ];

  @override
  void save() => _saved.add(_shift);

  @override
  void restore() => _shift = _saved.removeLast();

  @override
  void translate(double dx, double dy) => _shift += Offset(dx, dy);

  @override
  void drawPath(Path path, Paint paint) => draws.add(_Draw('path', paint.color, paint.style));

  @override
  void drawOval(Rect rect, Paint paint) => draws.add(_Draw('oval', paint.color, paint.style));

  @override
  void drawCircle(Offset c, double radius, Paint paint) => draws.add(_Draw('circle', paint.color, paint.style));

  @override
  void drawImageRect(Image image, Rect src, Rect dst, Paint paint) {
    draws.add(_Draw('image', paint.color, paint.style));
    images.add((image: image, dst: dst.shift(_shift)));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

RallyTrack _trackWith(List<RallyItemSpec> specs) => RallyTrack(
  id: 'probe',
  waypoints: RallyTrack.loopA.waypoints,
  items: specs,
  corners: const [],
  rabbitProgress: RallyTrack.loopA.rabbitProgress,
);

RallyView _one(RallyItemKind kind) => RallyView(track: _trackWith([RallyItemSpec(kind, 1)]), time: 1.5, cars: const []);

RallyView _rabbit({bool warning = false, bool active = false}) => RallyView(
  track: _trackWith(const []),
  time: 1.5,
  cars: const [],
  rabbitWarningRemaining: warning ? 1.0 : 0,
  rabbitActive: active,
);

double _ratio(Color a, Color b) {
  double lum(Color c) {
    double lin(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
    return 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b);
  }

  final hi = math.max(lum(a), lum(b));
  final lo = math.min(lum(a), lum(b));
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final stage = RallyStage.fit(const Size(1920, 1080));

  _Cv paint(
    RallyView view,
    RallyClayScenery clay, {
    RallyDetail detail = RallyDetail.normal,
    bool daylight = true,
    double time = 1.5,
  }) {
    final c = _Cv();
    paintRallyItems(c, stage, view, detail: detail, time: time, daylight: daylight, clay: clay);
    return c;
  }

  RallyClayScenery newClay() {
    final clay = RallyClayScenery();
    addTearDown(clay.dispose);
    return clay;
  }

  group('draw budget per kind', () {
    // kind: (normal, low). A cached kind is one picture (plus a shadow oval for the floaters at normal detail).
    const cached = {RallyItemKind.bolt: (2, 1), RallyItemKind.shield: (2, 1), RallyItemKind.cone: (1, 1)};
    for (final MapEntry(key: kind, value: (normal, low)) in cached.entries) {
      test('${kind.name}: $normal draws at normal, $low at low, one of them the cached picture', () {
        final clay = newClay();
        final n = paint(_one(kind), clay);
        expect(n.draws.length, normal);
        expect(n.images.length, 1);
        final l = paint(_one(kind), clay, detail: RallyDetail.low);
        expect(l.draws.length, low);
        expect(l.images.length, 1);
      });
    }

    test('rabbit: 2 draws at normal (shadow and picture), 1 at low', () {
      final clay = newClay();
      expect(paint(_rabbit(active: true), clay).draws.length, 2);
      expect(paint(_rabbit(active: true), clay).images.length, 1);
      expect(paint(_rabbit(active: true), clay, detail: RallyDetail.low).draws.length, 1);
    });

    test('pad: ink outline, top face, one or two side faces and the arrow at normal; top and arrow at low', () {
      final clay = newClay();
      final n = paint(_one(RallyItemKind.pad), clay);
      expect(n.draws.length, inInclusiveRange(4, 5));
      expect(n.images, isEmpty, reason: 'a pad turns with the road, so it is drawn live');
      expect(paint(_one(RallyItemKind.pad), clay, detail: RallyDetail.low).draws.length, 2);
    });

    test('puddle: rim, body and shine at normal, the body alone at low', () {
      final clay = newClay();
      expect(paint(_one(RallyItemKind.puddle), clay).draws.length, 3);
      expect(paint(_one(RallyItemKind.puddle), clay, detail: RallyDetail.low).draws.length, 1);
    });

    test('warning stripe: band and bars at normal, the band at low', () {
      final clay = newClay();
      expect(paint(_rabbit(warning: true), clay).draws.length, 2);
      expect(paint(_rabbit(warning: true), clay, detail: RallyDetail.low).draws.length, 1);
    });
  });

  group('the whole item layer', () {
    final busy = RallyView(
      track: RallyTrack.loopA,
      time: 1.5,
      cars: const [],
      rabbitWarningRemaining: 1,
      rabbitActive: true,
    );

    test('loop A with the warning and the rabbit stays under 70 draws at normal and 30 at low', () {
      final clay = newClay();
      final normal = paint(busy, clay);
      final low = paint(busy, clay, detail: RallyDetail.low);
      // ignore: avoid_print
      print('clay items: ${normal.draws.length} draws normal, ${low.draws.length} low');
      expect(normal.draws.length, lessThanOrEqualTo(70));
      expect(low.draws.length, lessThanOrEqualTo(30));
      expect(normal.draws.length, greaterThan(low.draws.length));
    });

    test('the pictures are built once per light, not once per frame (at most 4 kinds)', () {
      final clay = newClay();
      for (var i = 0; i < 6; i++) {
        paint(busy, clay, time: 1.5 + i * 0.1);
      }
      expect(clay.buildCount, lessThanOrEqualTo(4));
      expect(clay.buildCount, greaterThan(0));
      final built = clay.buildCount;
      paint(busy, clay, time: 9);
      expect(clay.buildCount, built, reason: 'a later frame adds none');
    });

    test('night rebuilds and disposes the day pictures', () {
      final clay = newClay();
      paint(busy, clay);
      final day = clay.imageFor('bolt', daylight: true, unit: stage.unit)!;
      paint(busy, clay, daylight: false);
      expect(day.debugDisposed, isTrue);
      expect(clay.liveCount, lessThanOrEqualTo(4));
    });

    test(
      'with no clay cache the layer draws no picture (switch off; its counts are pinned in rally_item_painter_test)',
      () {
        final today = _Cv();
        paintRallyItems(today, stage, busy, time: 1.5, daylight: true);
        expect(today.images, isEmpty);
        expect(today.draws, isNotEmpty);
      },
    );
  });

  group('where the pictures stand', () {
    test('a cone stands on its spot: foot inside the picture, nothing wider than a tile', () {
      final clay = newClay();
      const spec = RallyItemSpec(RallyItemKind.cone, 1);
      final at = rallyItemPosition(_trackWith([spec]), spec);
      final foot = stage.project(at.dx, at.dy);
      final dst = paint(_one(RallyItemKind.cone), clay).images.single.dst;
      expect(dst.left, lessThan(foot.dx));
      expect(dst.right, greaterThan(foot.dx));
      expect(dst.bottom, greaterThanOrEqualTo(foot.dy));
      expect(dst.top, lessThan(foot.dy - 0.2 * stage.tileWidth), reason: 'the cone is about 0.34 tile tall');
      expect(dst.width, lessThan(stage.tileWidth));
    });

    test('a bolt floats: its picture is centered above its spot', () {
      final clay = newClay();
      const spec = RallyItemSpec(RallyItemKind.bolt, 1);
      final at = rallyItemPosition(_trackWith([spec]), spec);
      final foot = stage.project(at.dx, at.dy);
      final dst = paint(_one(RallyItemKind.bolt), clay).images.single.dst;
      expect((dst.center.dx - foot.dx).abs(), lessThan(0.1 * stage.tileWidth));
      expect(dst.center.dy, lessThan(foot.dy - 0.15 * stage.tileWidth));
    });

    test('the bob moves the picture and builds nothing new; at low nothing bobs', () {
      final clay = newClay();
      final a = paint(_one(RallyItemKind.shield), clay, time: 0.0).images.single.dst;
      final built = clay.buildCount;
      final b = paint(_one(RallyItemKind.shield), clay, time: 0.5).images.single.dst;
      expect(clay.buildCount, built);
      expect(a.top, isNot(closeTo(b.top, 0.01)));
      final l1 = paint(_one(RallyItemKind.shield), clay, detail: RallyDetail.low, time: 0.0).images.single.dst;
      final l2 = paint(_one(RallyItemKind.shield), clay, detail: RallyDetail.low, time: 0.5).images.single.dst;
      expect(l1.top, closeTo(l2.top, 0.001));
    });

    test('the pictures are no taller than 2 tiles or wider than 1 tile and are 4 in all', () {
      final clay = newClay();
      for (final key in ['bolt', 'shield', 'cone', 'rabbit']) {
        final built = clay.build(key, daylight: true, unit: stage.unit);
        expect(built.image.width, greaterThan(4), reason: key);
        expect(built.image.height, lessThan(2 * rallyTileUnits), reason: key);
        expect(built.image.width, lessThan(rallyTileUnits), reason: key);
        built.image.dispose();
      }
    });
  });

  group('F5 the bolt and the shield read as a bolt and a shield', () {
    // The pictures are read back as pixels at 3 device pixels per logical pixel (a plain async test, no runAsync).
    Future<({int w, int h, List<int> px})> pixels(String key, {required bool daylight}) async {
      final clay = RallyClayScenery(devicePixelRatio: 3);
      final built = clay.build(key, daylight: daylight, unit: stage.unit);
      final data = await built.image.toByteData();
      final out = (w: built.image.width, h: built.image.height, px: data!.buffer.asUint8List().toList());
      built.image.dispose();
      clay.dispose();
      return out;
    }

    // Opaque pixels per row (alpha over half).
    List<int> rowWidths(({int w, int h, List<int> px}) p) => [
      for (var y = 0; y < p.h; y++)
        [for (var x = 0; x < p.w; x++) p.px[(y * p.w + x) * 4 + 3]].where((a) => a > 128).length,
    ];

    test('the night bolt is the day bolt: its colors keep the day value at night', () async {
      final day = await pixels('bolt', daylight: true);
      final night = await pixels('bolt', daylight: false);
      expect(night.w, day.w);
      expect(night.h, day.h);
      expect(night.px, day.px, reason: 'a bolt is a lit pickup: gold at night, not olive');
      final dayShield = await pixels('shield', daylight: true);
      final nightShield = await pixels('shield', daylight: false);
      expect(nightShield.px, isNot(dayShield.px), reason: 'the shield still takes the night shade');
    });

    test('the shield has a flat top edge and one lowest point', () async {
      final rows = rowWidths(await pixels('shield', daylight: true));
      final first = rows.indexWhere((n) => n > 0);
      final last = rows.lastIndexWhere((n) => n > 0);
      final height = last - first + 1;
      final widest = rows.reduce(math.max);
      expect(widest, greaterThan(20));
      // A flat top: a little below the top the shield is already almost as wide as it ever gets.
      expect(rows[first + (0.08 * height).round()], greaterThanOrEqualTo(0.8 * widest), reason: 'flat top');
      // A pointed bottom: a little above the lowest row it is narrow, and the last row is a short tip.
      expect(rows[last - (0.08 * height).round()], lessThanOrEqualTo(0.35 * widest), reason: 'pointed bottom');
      expect(rows[last], lessThanOrEqualTo(0.15 * widest), reason: 'one lowest point');
    });
  });

  group('contrast (graphics floor 3:1, as rally_day_ground_contrast_test)', () {
    const floor = 3.0;

    test('the clay pad arrow reads on the plate top, day and night', () {
      for (final daylight in [true, false]) {
        final fills = paint(_one(RallyItemKind.pad), newClay(), daylight: daylight).fills;
        final arrow = fills.last.color;
        final top = fills[fills.length - 2].color;
        expect(_ratio(arrow, top), greaterThanOrEqualTo(floor), reason: 'daylight $daylight');
      }
    });

    test('the clay pad and item outline is the City ink, 3:1 off the day road', () {
      final strokes = paint(_one(RallyItemKind.pad), newClay()).draws.where((d) => d.style == PaintingStyle.stroke);
      expect(strokes, isNotEmpty);
      for (final s in strokes) {
        expect(s.color.toARGB32(), CityPalette.ink.toARGB32());
      }
      expect(_ratio(CityPalette.ink, CityDayPalette.road), greaterThanOrEqualTo(floor));
    });

    test('the clay warning bars read on the band at its faintest blink, over the day road', () {
      final fills = paint(_rabbit(warning: true), newClay()).fills;
      final band = fills.first.color;
      final bars = fills.last.color;
      expect(band.a, lessThan(1.0), reason: 'the band blinks');
      // The faintest the blink goes is 0.55 of the band's own alpha range start (see the painter's doc).
      final faint = band.withValues(alpha: 0.55);
      final bandOnRoad = Color.alphaBlend(faint, CityDayPalette.road);
      final barsOnBand = Color.alphaBlend(bars, bandOnRoad);
      expect(_ratio(barsOnBand, bandOnRoad), greaterThanOrEqualTo(floor));
    });
  });
}
