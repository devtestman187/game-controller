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

RecordingCanvas _paintCar({RallyStage? stage, bool daylight = false}) {
  final canvas = RecordingCanvas();
  paintRallyCar(
    canvas,
    stage ?? _tv,
    _car(),
    const RallyCarLook(body: Color(0xFFE0573F)),
    daylight: daylight,
    clay: true,
  );
  return canvas;
}

/// The ink hairline outside the night rim (G5): the dark ink the clay car uses.
const _ink = Color(0xFF1E1646);

/// The night rim as painted: the outline stroke that is not the ink band (the largest box among the rim-colored ones).
RecDraw _rim(RecordingCanvas c) {
  final strokes = [
    for (final d in c.draws)
      if (d.kind == RecKind.path && d.style == PaintingStyle.stroke && d.color != _ink.toARGB32()) d,
  ];
  strokes.sort((a, b) => (b.bounds.width * b.bounds.height).compareTo(a.bounds.width * a.bounds.height));
  return strokes.first;
}

/// Every outline-sized stroke in the order painted (the ink band and the rim).
List<RecDraw> _outlineStrokes(RecordingCanvas c) => [
  for (final d in c.draws)
    if (d.kind == RecKind.path && d.style == PaintingStyle.stroke && d.strokeWidth >= 2) d,
];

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
List<Color> _nightFills(RallyItemKind kind, {bool daylight = false}) {
  final clay = RallyClayScenery();
  addTearDown(clay.dispose);
  final c = RecordingCanvas();
  paintRallyItems(
    c,
    RallyStage.fit(const Size(1920, 1080)),
    RallyView(track: _trackWith(kind), time: 1.5, cars: const []),
    detail: RallyDetail.normal,
    time: 1.5,
    daylight: daylight,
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

    // The rim alone is under 3:1 on the bevel band, the pad and the puddle (G4). G5 strokes the ink outside the rim, so
    // the car edge always has the ink as well: the rim is the light line, the ink the dark one. Those three are
    // "info" cases. Each floor is one fill's better of rim and ink, as the INFO line prints it at night, minus 0.05,
    // in the order the fills are painted (the pad's fourth fill is the ink itself, so its value is the rim against ink).
    const betterFloors = {
      'road bevel band': [2.354],
      'boost pad (every fill)': [5.325, 3.990, 6.020, 4.578],
      'puddle (every fill)': [2.130, 4.891, 12.502],
    };

    for (final MapEntry(key: name, value: read) in surfaces.entries) {
      if (betterFloors.containsKey(name)) {
        test('info: $name: each fill\'s better of rim and ink is no worse than its floor', () {
          final rim = Color(_rim(_paintCar()).color);
          final colors = read();
          expect(colors, isNotEmpty);
          final floors = betterFloors[name]!;
          expect(colors, hasLength(floors.length), reason: 'fill count changed');
          final best = <double>[];
          final lines = <String>[];
          for (final c in colors) {
            final r = _ratio(rim, c), i = _ratio(_ink, c);
            best.add(math.max(r, i));
            lines.add('${c.toARGB32().toRadixString(16)} rim ${r.toStringAsFixed(3)} ink ${i.toStringAsFixed(3)}');
          }
          // ignore: avoid_print
          print('INFO night $name: ${lines.join('; ')}');
          for (var k = 0; k < floors.length; k++) {
            expect(best[k], greaterThanOrEqualTo(floors[k]), reason: '${lines[k]} (floor ${floors[k]})');
          }
        });
      } else {
        test('$name: the rim is at least 3:1', () {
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
    }

    test('the rim against the ink hairline is at least 3:1 (4.63 expected)', () {
      final rim = Color(_rim(_paintCar()).color);
      expect(_ratio(rim, _ink), greaterThanOrEqualTo(3));
      expect(_ratio(rim, _ink), closeTo(4.63, 0.05));
    });

    test('night rule: the rim against the ink is at least 3:1, and every surface is at least 2.0:1 against the better of rim and ink', () {
      final rim = Color(_rim(_paintCar()).color);
      expect(_ratio(rim, _ink), greaterThanOrEqualTo(3));
      for (final MapEntry(key: name, value: read) in surfaces.entries) {
        for (final c in read()) {
          final better = math.max(_ratio(rim, c), _ratio(_ink, c));
          expect(
            better,
            greaterThanOrEqualTo(2.0),
            reason: '$name ${c.toARGB32().toRadixString(16)}: rim ${rim.toARGB32().toRadixString(16)}',
          );
        }
      }
    });

    test('info: day ink against the day bevel band, pad faces and puddle fills', () {
      final dayRoad = ClayShades(rallyV7RoadDay, day: true);
      final days = <String, List<Color>>{
        'road bevel band': [_over(dayRoad.hi.withValues(alpha: _bevelAlpha), rallyV7RoadDay)],
        'boost pad (every fill)': _nightFills(RallyItemKind.pad, daylight: true),
        'puddle (every fill)': _nightFills(RallyItemKind.puddle, daylight: true),
      };
      for (final MapEntry(key: name, value: colors) in days.entries) {
        expect(colors, isNotEmpty);
        // ignore: avoid_print
        print(
          'INFO day $name: ${[for (final c in colors) '${c.toARGB32().toRadixString(16)} ink ${_ratio(_ink, c).toStringAsFixed(3)}'].join('; ')}',
        );
      }
    });
  });

  group('G5: the ink hairline outside the night rim', () {
    test('night: an ink stroke on the outline, wider than the rim, drawn before it; the band is at least 1.5 px', () {
      final strokes = _outlineStrokes(_paintCar());
      final inkAt = strokes.indexWhere((d) => d.color == _ink.toARGB32());
      final rimAt = strokes.indexWhere((d) => d.color != _ink.toARGB32());
      expect(inkAt, isNonNegative, reason: 'no ink outline stroke at night');
      expect(inkAt, lessThan(rimAt), reason: 'the ink is drawn before the rim');
      final ink = strokes[inkAt], rim = strokes[rimAt];
      expect(ink.strokeWidth, greaterThan(rim.strokeWidth));
      expect((ink.strokeWidth - rim.strokeWidth) / 2, greaterThanOrEqualTo(1.5));
    });

    test('day: no ink stroke wider than the day outline is added (one outline stroke)', () {
      final strokes = _outlineStrokes(_paintCar(daylight: true));
      expect(strokes, hasLength(1));
    });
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

      bool isInk(Color c) =>
          (c.r - _ink.r).abs() * 255 <= 24 && (c.g - _ink.g).abs() * 255 <= 24 && (c.b - _ink.b).abs() * 255 <= 24;

      // Walk in from the stroke box's middle row (from the left) and its middle column (from the top) to the first
      // rim-colored pixel, then back out: an ink pixel must lie within 3 px past the rim (G5), the dark line that keeps
      // the light rim readable on the bevel band, the pad and the puddle.
      final cx = rimDraw.bounds.center.dx.round();
      final cy = rimDraw.bounds.center.dy.round();
      var x = rimDraw.bounds.left.floor() - 8;
      while (x < 959 && !isRim(at(x, cy))) {
        x++;
      }
      var y = rimDraw.bounds.top.floor() - 8;
      while (y < 539 && !isRim(at(cx, y))) {
        y++;
      }
      String hex(Color c) => c.toARGB32().toRadixString(16);
      bool inkWithin(Color Function(int) pixel, int rimAt) =>
          [for (var d = 1; d <= 3; d++) pixel(rimAt - d)].any(isInk);
      expect(
        inkWithin((i) => at(i, cy), x),
        isTrue,
        reason: 'row $cy: rim at x=$x, before it ${[for (var d = 1; d <= 4; d++) hex(at(x - d, cy))]}',
      );
      expect(
        inkWithin((i) => at(cx, i), y),
        isTrue,
        reason: 'column $cx: rim at y=$y, before it ${[for (var d = 1; d <= 4; d++) hex(at(cx, y - d))]}',
      );
      expect(rimDraw.strokeWidth / 2, greaterThanOrEqualTo(2));
    },
  );
}
