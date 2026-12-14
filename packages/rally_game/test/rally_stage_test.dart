import 'dart:ui' show Offset, Rect, Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';

void main() {
  test('the tile constants match the City board (129.5 wide, 2:1 steps, rise divisor 4)', () {
    expect(rallyTileUnits, 129.5);
    expect(rallyIsoStepX, 64.75);
    expect(rallyIsoStepY, 32.375);
    expect(rallyBoardRiseDivisor, 4);
  });

  test('project of (0,0) and (14,14) on the 1920x1080 stage', () {
    final stage = RallyStage.fit(const Size(1920, 1080));
    expect(stage.unit, 1);
    expect(stage.tileWidth, 129.5);
    // Board top = 500 - 14 * 129.5 / 4 = 46.75; (14,14) is 28 steps of 32.375 lower.
    final top = stage.project(0, 0);
    expect(top.dx, closeTo(960, 1e-9));
    expect(top.dy, closeTo(46.75, 1e-9));
    final bottom = stage.project(14, 14);
    expect(bottom.dx, closeTo(960, 1e-9));
    expect(bottom.dy, closeTo(953.25, 1e-9));
  });

  test('project moves 64.75 right and 32.375 down per tile of x, and height lifts by whole tiles', () {
    final stage = RallyStage.fit(const Size(1920, 1080));
    final a = stage.project(3, 2);
    final b = stage.project(4, 2);
    expect(b.dx - a.dx, closeTo(64.75, 1e-9));
    expect(b.dy - a.dy, closeTo(32.375, 1e-9));
    final c = stage.project(3, 3);
    expect(c.dx - a.dx, closeTo(-64.75, 1e-9));
    expect(stage.project(3, 2, 0.5).dy, closeTo(a.dy - 64.75, 1e-9));
  });

  test('fit centers the stage on a wider screen and scales to the height', () {
    final stage = RallyStage.fit(const Size(2400, 1080));
    expect(stage.unit, 1);
    expect(stage.rect, const Rect.fromLTWH(240, 0, 1920, 1080));
    expect(stage.project(0, 0), const Offset(1200, 46.75));
  });

  test('fit centers the stage on a taller screen and scales to the width', () {
    final stage = RallyStage.fit(const Size(960, 960));
    expect(stage.unit, 0.5);
    expect(stage.tileWidth, 64.75);
    expect(stage.rect, const Rect.fromLTWH(0, 210, 960, 540));
    final p = stage.project(0, 0);
    expect(p.dx, closeTo(480, 1e-9));
    expect(p.dy, closeTo(210 + 46.75 * 0.5, 1e-9));
  });

  test('the whole ground diamond stays inside the screen at 1920x1080 and 1280x800', () {
    for (final size in const [Size(1920, 1080), Size(1280, 800)]) {
      final stage = RallyStage.fit(size);
      expect(stage.project(14, 0).dx, lessThan(size.width), reason: '$size');
      expect(stage.project(0, 14).dx, greaterThan(0), reason: '$size');
      expect(stage.project(0, 0).dy, greaterThan(0), reason: '$size');
      expect(stage.project(14, 14).dy, lessThan(size.height), reason: '$size');
    }
  });

  test('RallyDetail has normal and low', () {
    expect(RallyDetail.values, [RallyDetail.normal, RallyDetail.low]);
  });
}
