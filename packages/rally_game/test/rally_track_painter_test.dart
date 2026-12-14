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
  bool daylight = false,
}) {
  final canvas = _CountingCanvas();
  paintRallyTrack(
    canvas,
    _stage,
    RallyTrack.loopA,
    skids: skids,
    cars: cars,
    detail: detail,
    time: time,
    daylight: daylight,
  );
  return canvas.draws;
}

int _withColor(List<_Draw> d, Color c) => d.where((e) => e.color == _Argb.of(c)).length;

void main() {
  test('loop A at normal detail stays well under the path budget', () {
    final n = _paint().length;
    // Ground 2, faces 2, top 1, outline 1, dashes 1, curbs 5: twelve paths, whatever the loop's shape.
    expect(n, lessThanOrEqualTo(14));
    expect(n, greaterThan(8));
  });

  test('low detail draws fewer paths than normal', () {
    expect(_paint(detail: RallyDetail.low).length, lessThan(_paint().length));
  });

  test('low detail drops the two faces and the outline, and keeps the top', () {
    final normal = _paint();
    final low = _paint(detail: RallyDetail.low);
    final road = _Argb.of(CityDayPalette.road);
    expect(normal.where((d) => d.color == road && d.style == PaintingStyle.fill).length, 1);
    expect(low.where((d) => d.color == road && d.style == PaintingStyle.fill).length, 1);
    expect(normal.length - low.length, 3);
    expect(low.where((d) => d.style == PaintingStyle.stroke), isEmpty);
  });

  test('the road is one ribbon: two darker faces, then one top, then one ink outline', () {
    final d = _paint();
    final faceLeft = _Argb.of(cityDarken(CityDayPalette.road, 0.30));
    final faceRight = _Argb.of(cityDarken(CityDayPalette.road, 0.46));
    final road = _Argb.of(CityDayPalette.road);
    final ink = _Argb.of(ToyColors.sunny.ink);
    // Paint stores float channels, so a face color can differ from the palette's by one step.
    bool near(_Argb a, _Argb b) {
      for (final shift in [0, 8, 16, 24]) {
        if ((((a.value >> shift) & 0xFF) - ((b.value >> shift) & 0xFF)).abs() > 1) return false;
      }
      return true;
    }

    final iLeft = d.indexWhere((e) => near(e.color, faceLeft));
    final iRight = d.indexWhere((e) => near(e.color, faceRight));
    final iTop = d.indexWhere((e) => e.color == road && e.style == PaintingStyle.fill);
    final iInk = d.indexWhere((e) => e.color == ink && e.style == PaintingStyle.stroke);
    expect(d.where((e) => near(e.color, faceLeft)).length, 1);
    expect(d.where((e) => near(e.color, faceRight)).length, 1);
    expect(iLeft, lessThan(iTop));
    expect(iRight, lessThan(iTop));
    expect(iInk, greaterThan(iTop));
  });

  test('the painted ribbon edge is the sim edge: half the road width from the centerline', () {
    final track = RallyTrack.loopA;
    final edges = rallyRoadEdgePoints(track);
    expect(edges.left.length, greaterThan(100));
    expect(edges.right.length, edges.left.length);
    expect(edges.progress.length, edges.left.length);
    final half = RallyRules.roadWidthTiles / 2;
    for (var i = 0; i < edges.left.length; i++) {
      for (final p in [edges.left[i], edges.right[i]]) {
        expect(track.distanceToCenterline(p.dx, p.dy), closeTo(half, 0.01), reason: 'sample $i');
        expect(track.isOnRoad(p.dx, p.dy), isTrue);
      }
      // The two edges sit on opposite sides of the centerline at the same progress.
      final c = track.pointAt(edges.progress[i]);
      expect((edges.left[i].dx + edges.right[i].dx) / 2, closeTo(c.dx, 0.01));
      expect((edges.left[i].dy + edges.right[i].dy) / 2, closeTo(c.dy, 0.01));
    }
    // About a quarter tile apart along the loop, and covering all of it.
    for (var i = 1; i < edges.progress.length; i++) {
      expect(edges.progress[i] - edges.progress[i - 1], closeTo(track.length / edges.progress.length, 1e-9));
    }
    expect(edges.progress.first, 0);
    expect(edges.progress.last, lessThan(track.length));
    expect(track.length / edges.progress.length, lessThanOrEqualTo(0.26));
  });

  test('the ground checker uses the City night board colors, and no day grass', () {
    final d = _paint();
    // The City board's two checker shades: the board 0xFF30297A and the tray 0xFF3D3592.
    expect(_withColor(d, const Color(0xFF30297A)), 1);
    expect(_withColor(d, const Color(0xFF3D3592)), 1);
    expect(_withColor(d, CityDayPalette.grassLight), 0);
    expect(_withColor(d, CityDayPalette.grassDark), 0);
  });

  test('by day the ground checker is the City day grass pair, and no night board colors (L3b-7)', () {
    final d = _paint(daylight: true);
    // CityDayPalette: grassLight 0xFF7ACB5A, grassDark 0xFF63B94A.
    expect(_withColor(d, const Color(0xFF7ACB5A)), 1);
    expect(_withColor(d, const Color(0xFF63B94A)), 1);
    expect(_withColor(d, const Color(0xFF30297A)), 0);
    expect(_withColor(d, const Color(0xFF3D3592)), 0);
    expect(d.length, _paint().length, reason: 'the same two ground paths as at night');
  });

  test('curbs show all four district colors and paper white', () {
    final d = _paint();
    for (final id in ['cog-hill', 'candy-harbour', 'pepper-park', 'lantern-ridge']) {
      expect(_withColor(d, CityPalette.districtColour(id)), 1, reason: id);
    }
    expect(_withColor(d, CityPalette.paper), 1);
  });

  test('skid marks are one stroke: City night navy at night, City day violet by day', () {
    final skids = [for (var i = 0; i < 10; i++) RallySkid(3 + i * 0.1, 2.5, 0)];
    // City's tree-shadow colors (toy_light.dart): the night navy at 55%, and the day violet.
    final night = _paint(skids: skids);
    expect(night.length, _paint().length + 1);
    final nightSkid = night.firstWhere((d) => d.color == _Argb.of(const Color(0x8C121E4E)));
    expect(nightSkid.style, PaintingStyle.stroke);
    expect(_withColor(night, const Color(0x593B3A8C)), 0);
    final day = _paint(skids: skids, daylight: true);
    expect(day.length, _paint(daylight: true).length + 1);
    final daySkid = day.firstWhere((d) => d.color == _Argb.of(const Color(0x593B3A8C)));
    expect(daySkid.style, PaintingStyle.stroke);
    expect(_withColor(day, const Color(0x8C121E4E)), 0);
  });

  test('skid marks add one dark stroke at normal and none at low', () {
    final skids = [for (var i = 0; i < 10; i++) RallySkid(3 + i * 0.1, 2.5, 0)];
    final base = _paint().length;
    final withSkids = _paint(skids: skids);
    expect(withSkids.length, base + 1);
    final skid = withSkids.firstWhere((d) => d.color == _Argb.of(const Color(0x8C121E4E)));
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
