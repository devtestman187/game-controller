import 'dart:math' as math;
import 'dart:ui' show Canvas, Color, Paint, PaintingStyle, Path, Rect, Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';
import 'package:rally_game/src/view/rally_v7_look.dart';
import 'package:toy_look/toy_look.dart';

import 'rally_paint_recorder.dart';

/// A.2 of the Rally restyle: with the new look on (a [RallyArt] is present) the ground, the board edge and the track
/// paint in the v7 toy-town values. The literals below come from the locked ground values file (grass shades, road,
/// curb) and the House wall colours of the four districts, never from running the code under test.

typedef _Fill = ({Path path, int color, PaintingStyle style});

class _PathCanvas implements Canvas {
  final fills = <_Fill>[];

  @override
  void drawPath(Path path, Paint paint) => fills.add((path: path, color: paint.color.toARGB32(), style: paint.style));

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

final _stage = RallyStage.fit(const Size(1920, 1080));

const _grassDay = [0xFFA0EB86, 0xFFA3EF89, 0xFFA5F38B, 0xFFA8F78D, 0xFFAAFA8D];
const _grassNight = [0xFF223600, 0xFF243600, 0xFF243800, 0xFF243A00, 0xFF263A00];

/// Levels worked out by hand from n = sin(0.55gx+0.3) + sin(0.45gy+1.1) + 0.6 sin(0.3(gx+gy)), clamp(round(n), -2, 2).
const _hand = <(int, int, int)>[(0, 0, 1), (2, 2, 2), (4, 4, 1), (6, 6, -1), (8, 8, -2), (11, 11, 0)];

List<_Fill> _track({required bool daylight, required bool newLook}) {
  final canvas = _PathCanvas();
  paintRallyTrack(canvas, _stage, RallyTrack.loopA, daylight: daylight, newLook: newLook);
  return canvas.fills;
}

double _ratio(Color a, Color b) {
  double lum(Color c) {
    double lin(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
    return 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b);
  }

  return (math.max(lum(a), lum(b)) + 0.05) / (math.min(lum(a), lum(b)) + 0.05);
}

void main() {
  test('the grass level of a tile follows the art formula (hand-worked tiles, all five levels)', () {
    for (final (gx, gy, level) in _hand) {
      expect(rallyV7GrassLevel(gx, gy), level, reason: 'tile $gx,$gy');
    }
  });

  test('the grass colour of a level is the day or night value of the values file', () {
    for (var level = -2; level <= 2; level++) {
      expect(rallyV7GrassColor(level, daylight: true).toARGB32(), _grassDay[level + 2]);
      expect(rallyV7GrassColor(level, daylight: false).toARGB32(), _grassNight[level + 2]);
    }
  });

  for (final daylight in [true, false]) {
    final name = daylight ? 'day' : 'night';
    final palette = daylight ? _grassDay : _grassNight;

    test('$name: every tile centre is painted in its own shade and in no other grass shade', () {
      final fills = _track(daylight: daylight, newLook: true);
      for (var gy = 0; gy < RallyRules.boardTiles; gy++) {
        for (var gx = 0; gx < RallyRules.boardTiles; gx++) {
          final level = rallyV7GrassLevel(gx, gy);
          final centre = _stage.project(gx + 0.5, gy + 0.5);
          for (var s = 0; s < 5; s++) {
            final inside = fills.where((f) => f.color == palette[s] && f.path.contains(centre)).isNotEmpty;
            expect(inside, s == level + 2, reason: '$name tile $gx,$gy shade ${s - 2}');
          }
        }
      }
    });

    test('$name: the road top and the cream curb tops use the v7 values', () {
      final fills = _track(daylight: daylight, newLook: true);
      final road = daylight ? 0xFFFCF8D2 : 0xFF4C3A00;
      final curb = daylight ? 0xFFFFF7E4 : 0xFF4E3E14;
      expect(fills.where((f) => f.color == road && f.style == PaintingStyle.fill).length, 1);
      expect(fills.where((f) => f.color == curb).length, 1);
    });

    test('$name: the racing stripes are the four corner colours, one path each', () {
      final fills = _track(daylight: daylight, newLook: true);
      for (final stripe in const [0xFFFFA14C, 0xFFFF7DA1, 0xFF43D3B3, 0xFFF5CE33]) {
        expect(fills.where((f) => f.color == stripe).length, 1, reason: '$name stripe ${stripe.toRadixString(16)}');
      }
    });
  }

  test('the stripe colours keep today\'s curb spots: same four quarters, same bounds', () {
    final on = _track(daylight: true, newLook: true);
    final off = _track(daylight: true, newLook: false);
    Rect box(List<_Fill> f, int color) => f.firstWhere((x) => x.color == color).path.getBounds();
    // Today's quarter paths are cog, candy, pepper, lantern; the new ones sit at the same bounds.
    final today = [0xFFFF8A1F, 0xFFFF5C8A, 0xFF14C8A0, 0xFFF2C200];
    final now = [0xFFFFA14C, 0xFFFF7DA1, 0xFF43D3B3, 0xFFF5CE33];
    for (var q = 0; q < 4; q++) {
      expect(box(on, now[q]), box(off, today[q]), reason: 'quarter $q');
    }
  });

  test('off (newLook false, the default) paints today\'s colours and none of the v7 values', () {
    final off = _track(daylight: true, newLook: false);
    final colours = {for (final f in off) f.color};
    expect(colours, contains(CityDayPalette.grassLight.toARGB32()));
    expect(colours, contains(CityDayPalette.road.toARGB32()));
    expect(colours, isNot(contains(0xFFFCF8D2)));
    expect(colours.intersection({..._grassDay, ..._grassNight}), isEmpty);
    final canvas = _PathCanvas();
    paintRallyTrack(canvas, _stage, RallyTrack.loopA, daylight: true);
    expect([for (final f in canvas.fills) f.color], [for (final f in off) f.color]);
  });

  test('the board edge off keeps today\'s faces; on it hangs from the level-0 grass like City\'s new look', () {
    for (final daylight in [true, false]) {
      final off = _PathCanvas();
      paintRallyBoardEdge(off, _stage, daylight: daylight);
      final today = daylight ? CityDayPalette.grassDark : CityPalette.tray;
      expect(off.fills.map((f) => f.color), [cityDarken(today, 0.6).toARGB32(), cityDarken(today, 0.75).toARGB32()]);
      final on = _PathCanvas();
      paintRallyBoardEdge(on, _stage, daylight: daylight, newLook: true);
      final base = Color(daylight ? 0xFFA5F38B : 0xFF243800);
      expect(on.fills.map((f) => f.color), [cityDarken(base, 0.30).toARGB32(), cityDarken(base, 0.46).toARGB32()]);
    }
  });

  test('the board painter takes the new look from its art, and paints today\'s board with none', () {
    RecordingCanvas paint({RallyArt? art, required bool daylight}) {
      final view = RallyView(track: RallyTrack.loopA, time: 1.5, cars: const []);
      final canvas = RecordingCanvas();
      RallyBoardPainter(
        view: view,
        looks: const {},
        daylight: daylight,
        art: art,
      ).paint(canvas, const Size(1920, 1080));
      return canvas;
    }

    final art = RallyArt(
      scenery: RallySpriteSet(day: const {}, night: const {}, tilePx: 384),
    );
    for (final daylight in [true, false]) {
      final off = paint(daylight: daylight).draws.map((d) => d.color).toSet();
      final on = paint(art: art, daylight: daylight).draws.map((d) => d.color).toSet();
      expect(on, contains(daylight ? 0xFFFCF8D2 : 0xFF4C3A00));
      expect(off, isNot(contains(daylight ? 0xFFFCF8D2 : 0xFF4C3A00)));
    }
  });

  test('roads read against the ground: day ink outline 3:1 off road and grass; night curb and road recorded', () {
    final ink = ToyColors.sunny.ink;
    final failures = <String>[];
    for (final ground in [0xFFFCF8D2, ..._grassDay]) {
      final r = _ratio(ink, Color(ground));
      if (r < 3.0) failures.add('ink on ${ground.toRadixString(16)} ${r.toStringAsFixed(2)}:1');
    }
    expect(failures, isEmpty, reason: failures.join('\n'));
    // At night the road is the dark pre-tint #4C3A00 on grass #243800: the racing stripes in the bright corner colours
    // are what separate them, each 3:1 off the road and off the grass.
    for (final stripe in const [0xFFFFA14C, 0xFFFF7DA1, 0xFF43D3B3, 0xFFF5CE33]) {
      expect(_ratio(Color(stripe), const Color(0xFF4C3A00)), greaterThanOrEqualTo(3.0), reason: 'on night road');
      expect(_ratio(Color(stripe), const Color(0xFF243800)), greaterThanOrEqualTo(3.0), reason: 'on night grass');
    }
  });
}
