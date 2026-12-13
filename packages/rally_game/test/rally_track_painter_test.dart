import 'dart:io';
import 'dart:ui' show Canvas, Color, Paint, PaintingStyle, Path, Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';
import 'package:toy_look/toy_look.dart';

/// One drawPath call: the path's bounds center y, its paint color and style.
typedef _Draw = ({double cy, _Argb color, PaintingStyle style});

/// A color compared by its 32-bit value: Paint stores floats, so == on Color can differ by rounding.
extension type const _Argb(int value) {
  _Argb.of(Color c) : value = c.toARGB32();
}

class _CountingCanvas implements Canvas {
  final draws = <_Draw>[];

  @override
  void drawPath(Path path, Paint paint) {
    final b = path.getBounds();
    draws.add((cy: b.center.dy, color: _Argb.of(paint.color), style: paint.style));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

RallyCarView _car({int tier = 0, double x = 5.5, double y = 2.5, double heading = 0}) => RallyCarView(
  id: 'a',
  x: x,
  y: y,
  heading: heading,
  speed: 3,
  driftTier: tier,
  boostRemaining: 0,
  progress: 3,
  lap: 0,
);

final _stage = RallyStage.fit(const Size(1920, 1080));

List<_Draw> _paint({
  RallyDetail detail = RallyDetail.normal,
  List<RallySkid> skids = const [],
  List<RallyCarView> cars = const [],
  double time = 0,
}) {
  final canvas = _CountingCanvas();
  paintRallyTrack(canvas, _stage, RallyTrack.loopA, skids: skids, cars: cars, detail: detail, time: time);
  return canvas.draws;
}

int _withColor(List<_Draw> d, Color c) => d.where((e) => e.color == _Argb.of(c)).length;

void main() {
  test('loop A at normal detail stays well under the path budget', () {
    final n = _paint().length;
    expect(n, lessThan(200));
    expect(n, greaterThan(34));
  });

  test('low detail draws fewer paths than normal', () {
    expect(_paint(detail: RallyDetail.low).length, lessThan(_paint().length));
  });

  test('road tops are drawn back to front by x + y, one per track tile', () {
    final tops = _paint()
        .where((d) => d.color == _Argb.of(CityDayPalette.road) && d.style == PaintingStyle.fill)
        .toList();
    expect(tops.length, RallyTrack.loopA.roadCells.length);
    for (var i = 1; i < tops.length; i++) {
      expect(tops[i].cy, greaterThanOrEqualTo(tops[i - 1].cy), reason: 'top $i is not behind top ${i - 1}');
    }
    final expected = [for (final t in RallyTrack.loopA.roadCells) _stage.project(t.x + 0.5, t.y + 0.5).dy]..sort();
    for (var i = 0; i < tops.length; i++) {
      expect(tops[i].cy, closeTo(expected[i], 1e-6));
    }
  });

  test('the ground checker uses the City night board colors, and no day grass', () {
    final d = _paint();
    // The City board's two checker shades: the board 0xFF30297A and the tray 0xFF3D3592.
    expect(_withColor(d, const Color(0xFF30297A)), 1);
    expect(_withColor(d, const Color(0xFF3D3592)), 1);
    expect(_withColor(d, CityDayPalette.grassLight), 0);
    expect(_withColor(d, CityDayPalette.grassDark), 0);
  });

  test('curbs show all four district colors and paper white', () {
    final d = _paint();
    for (final id in ['cog-hill', 'candy-harbour', 'pepper-park', 'lantern-ridge']) {
      expect(_withColor(d, CityPalette.districtColour(id)), 1, reason: id);
    }
    expect(_withColor(d, CityPalette.paper), 1);
  });

  test('skid marks add one dark stroke at normal and none at low', () {
    final skids = [for (var i = 0; i < 10; i++) RallySkid(3 + i * 0.1, 2.5, 0)];
    final base = _paint().length;
    final withSkids = _paint(skids: skids);
    expect(withSkids.length, base + 1);
    final skid = withSkids.firstWhere((d) => d.color == _Argb.of(rallySkidColor));
    expect(skid.style, PaintingStyle.stroke);
    expect(_paint(detail: RallyDetail.low, skids: skids).length, _paint(detail: RallyDetail.low).length);
  });

  test('skid marks are bounded: a huge list costs no more paths than a small one', () {
    final many = [for (var i = 0; i < 5000; i++) RallySkid(3 + (i % 50) * 0.1, 2.5, 0)];
    expect(_paint(skids: many).length, _paint(skids: [const RallySkid(3, 2.5, 0)]).length);
    expect(rallyMaxSkids, lessThan(1000));
  });

  test('sparks only appear for cars with driftTier above 0', () {
    expect(_withColor(_paint(cars: [_car()]), rallySparkTier1), 0);
    expect(_withColor(_paint(cars: [_car()]), rallySparkTier2), 0);
    final t1 = _paint(cars: [_car(tier: 1)]);
    expect(_withColor(t1, rallySparkTier1), 1);
    expect(_withColor(t1, rallySparkTier2), 0);
    final t2 = _paint(cars: [_car(tier: 2)]);
    expect(_withColor(t2, rallySparkTier2), 1);
    expect(_withColor(t2, rallySparkTier1), 0);
  });

  test('sparks are batched: eight drifting cars still add at most two paths', () {
    final base = _paint().length;
    final cars = [for (var i = 0; i < 8; i++) _car(tier: 1 + i % 2, x: 3.5 + i * 0.5)];
    expect(_paint(cars: cars).length, base + 2);
  });

  test('sparks move with time', () {
    final a = _paint(cars: [_car(tier: 1)]).firstWhere((d) => d.color == _Argb.of(rallySparkTier1));
    final b = _paint(cars: [_car(tier: 1)], time: 0.13).firstWhere((d) => d.color == _Argb.of(rallySparkTier1));
    expect(a.cy, isNot(closeTo(b.cy, 1e-9)));
  });

  test('rally_game does not depend on party_host', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec.contains('party_host'), isFalse);
    expect(pubspec.contains('toy_look'), isTrue);
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      expect(f.readAsStringSync().contains('party_host'), isFalse, reason: f.path);
    }
  });
}
