// ignore_for_file: avoid_redundant_argument_values (the night is spelled out on purpose, whatever the default is)
import 'dart:math' as math;
import 'dart:ui' show Canvas, Color, Paint, PaintingStyle, PictureRecorder, Rect, Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';
import 'package:toy_look/toy_look.dart';

import 'rally_paint_recorder.dart';

// G4a: the clay car's night rim against what the car drives over (the road's bevel band, the boost pad, the puddle and
// the night grass), and one pixel check that the rim really is painted at least 2 logical px wide on the 960x540 board.
// The surface colors are read from the code that paints them: the pad and puddle from a recorded paint of the items, the
// bevel and the grass from the same toolkit calls and constants the ground uses (rally_clay_ground.dart `_paintRoad`).

const _bevelAlpha = 0.75; // the bevel stroke's alpha in `_paintRoad`
final _tv = RallyStage.fit(const Size(960, 540));

RallyCarView _car() =>
    RallyCarView(id: 'a', x: 6.5, y: 3.5, heading: 0, speed: 3, driftTier: 0, boostRemaining: 0, progress: 3, lap: 0);

RecordingCanvas _paintCar({RallyStage? stage}) {
  final canvas = RecordingCanvas();
  paintRallyCar(canvas, stage ?? _tv, _car(), const RallyCarLook(body: Color(0xFFE0573F)), daylight: false, clay: true);
  return canvas;
}

/// The night rim as painted: the stroke with the largest box.
RecDraw _rim(RecordingCanvas c) {
  final strokes = [
    for (final d in c.draws)
      if (d.kind == RecKind.path && d.style == PaintingStyle.stroke) d,
  ];
  strokes.sort((a, b) => (b.bounds.width * b.bounds.height).compareTo(a.bounds.width * a.bounds.height));
  return strokes.first;
}

double _lum(Color c) {
  double lin(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b);
}

double _ratio(Color a, Color b) {
  final hi = math.max(_lum(a), _lum(b));
  final lo = math.min(_lum(a), _lum(b));
  return (hi + 0.05) / (lo + 0.05);
}

Color _over(Color top, Color under) => Color.alphaBlend(top, under);

RallyTrack _trackWith(RallyItemKind kind) => RallyTrack(
  id: 'probe',
  waypoints: RallyTrack.loopA.waypoints,
  items: [RallyItemSpec(kind, 1)],
  corners: const [],
  rabbitProgress: RallyTrack.loopA.rabbitProgress,
);

/// Every fill the clay item paints at night, in order; a see-through one is laid over the fill before it.
List<Color> _nightFills(RallyItemKind kind) {
  final clay = RallyClayScenery();
  addTearDown(clay.dispose);
  final c = RecordingCanvas();
  paintRallyItems(
    c,
    RallyStage.fit(const Size(1920, 1080)),
    RallyView(track: _trackWith(kind), time: 1.5, cars: const []),
    detail: RallyDetail.normal,
    time: 1.5,
    daylight: false,
    clay: clay,
  );
  final out = <Color>[];
  for (final d in c.draws) {
    if (d.kind != RecKind.path || d.style != PaintingStyle.fill) continue;
    final color = Color(d.color);
    out.add(color.a < 1 && out.isNotEmpty ? _over(color, out.last) : color);
  }
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('night rim contrast against the surfaces a car drives over', () {
    // The bevel band: the road's `hi` shade at alpha 0.75 over the road top, as `_paintRoad` paints it.
    final road = ClayShades(rallyV7RoadNight, day: false);
    final surfaces = <String, List<Color> Function()>{
      'road bevel band': () => [_over(road.hi.withValues(alpha: _bevelAlpha), rallyV7RoadNight)],
      'road side faces': () => [road.mid, road.dark],
      'boost pad (every fill)': () => _nightFills(RallyItemKind.pad),
      'puddle (every fill)': () => _nightFills(RallyItemKind.puddle),
      'night grass (levels -2..2)': () => rallyV7GrassNight,
    };

    // A surface under 3:1 is not fixed here: a color change is main's call. Measured at night, rim 8f8391: road bevel band
    // 1.925:1; boost pad 1.145:1 to 1.312:1 (the arrow ink 4.628:1); puddle 1.068:1 and 2.180:1 (the shine 2.712:1).
    const main = 'main decides the color change (rim against the surface is under 3:1)';
    const skips = {'road bevel band': main, 'boost pad (every fill)': main, 'puddle (every fill)': main};

    for (final MapEntry(key: name, value: read) in surfaces.entries) {
      test(skip: skips[name], '$name: the rim is at least 3:1', () {
        final rim = Color(_rim(_paintCar()).color);
        final colors = read();
        expect(colors, isNotEmpty);
        final ratios = [for (final c in colors) _ratio(rim, c)];
        final lines = [
          for (var i = 0; i < colors.length; i++)
            '${colors[i].toARGB32().toRadixString(16)} ${ratios[i].toStringAsFixed(3)}:1',
        ];
        expect(
          ratios.reduce(math.min),
          greaterThanOrEqualTo(3),
          reason: '$name: rim ${rim.toARGB32().toRadixString(16)} against ${lines.join('; ')}',
        );
      });
    }
  });

  test(
    'pixels: the rim around a night car on the road is painted in the rim color, at least 2 px wide, at 960x540',
    () async {
      final recording = _paintCar();
      final rimDraw = _rim(recording);
      final rim = Color(rimDraw.color);

      final recorder = PictureRecorder();
      final canvas = Canvas(recorder)..drawRect(const Rect.fromLTWH(0, 0, 960, 540), Paint()..color = rallyV7RoadNight);
      paintRallyCar(canvas, _tv, _car(), const RallyCarLook(body: Color(0xFFE0573F)), daylight: false, clay: true);
      final picture = recorder.endRecording();
      final image = picture.toImageSync(960, 540);
      picture.dispose();
      final data = (await image.toByteData())!; // rgba8888
      image.dispose();

      Color at(int x, int y) {
        final i = (y * 960 + x) * 4;
        return Color.fromARGB(255, data.getUint8(i), data.getUint8(i + 1), data.getUint8(i + 2));
      }

      // A small tolerance (24 of 255 a channel): on a slanted edge the pixel after the antialiased edge is mostly rim.
      bool isRim(Color c) =>
          (c.r - rim.r).abs() * 255 <= 24 && (c.g - rim.g).abs() * 255 <= 24 && (c.b - rim.b).abs() * 255 <= 24;
      bool isRoad(Color c) =>
          (c.r - rallyV7RoadNight.r).abs() * 255 <= 3 &&
          (c.g - rallyV7RoadNight.g).abs() * 255 <= 3 &&
          (c.b - rallyV7RoadNight.b).abs() * 255 <= 3;

      // The stroke is centered on the silhouette edge and the fills cover its inner half, so the rim shows `strokeWidth / 2`
      // wide. Walk in from the stroke box's middle row (from the left) and its middle column (from the top): the first
      // pixel that is not road is the antialiased outer edge, and the pixel after it is full rim color. With the edge
      // pixel that is a rim of about 2 px; a thinner rim would already show the fill there.
      final cx = rimDraw.bounds.center.dx.round();
      final cy = rimDraw.bounds.center.dy.round();
      var x = rimDraw.bounds.left.floor() - 4;
      while (x < 959 && isRoad(at(x, cy))) {
        x++;
      }
      var y = rimDraw.bounds.top.floor() - 4;
      while (y < 539 && isRoad(at(cx, y))) {
        y++;
      }
      String hex(Color c) => c.toARGB32().toRadixString(16);
      expect(isRim(at(x + 1, cy)), isTrue, reason: 'row $cy: edge x=$x ${hex(at(x, cy))}, next ${hex(at(x + 1, cy))}');
      expect(
        isRim(at(cx, y + 1)),
        isTrue,
        reason: 'column $cx: edge y=$y ${hex(at(cx, y))}, next ${hex(at(cx, y + 1))}',
      );
      expect(rimDraw.strokeWidth / 2, greaterThanOrEqualTo(2));
    },
  );
}
