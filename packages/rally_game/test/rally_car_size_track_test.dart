import 'dart:typed_data';
import 'dart:ui' show Canvas, Paint, Path, Rect, Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';

/// Keeps every drawn path with its paint color, so a test can pick out the skids and the sparks.
class _PathCanvas implements Canvas {
  final paths = <({Path path, int color})>[];

  @override
  void drawPath(Path path, Paint paint) => paths.add((path: path, color: paint.color.toARGB32()));

  @override
  Float64List getTransform() => Float64List.fromList([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

const _size = Size(1920, 1080);
const _carX = 5.5;
const _carY = 2.5;

RallyCarView _driftingCar() => RallyCarView(
  id: 'a',
  x: _carX,
  y: _carY,
  heading: 0,
  speed: 3,
  driftTier: 1,
  boostRemaining: 0,
  progress: 3,
  lap: 0,
);

/// The screen box of a rectangle of tiles centred on the car, from its four projected corners.
Rect _boxOf(RallyStage stage, double halfLength, double halfTrack) {
  final corners = [
    for (final sx in [-1.0, 1.0])
      for (final sy in [-1.0, 1.0]) stage.project(_carX + sx * halfLength, _carY + sy * halfTrack),
  ];
  return Rect.fromLTRB(
    corners.map((o) => o.dx).reduce((a, b) => a < b ? a : b),
    corners.map((o) => o.dy).reduce((a, b) => a < b ? a : b),
    corners.map((o) => o.dx).reduce((a, b) => a > b ? a : b),
    corners.map((o) => o.dy).reduce((a, b) => a > b ? a : b),
  );
}

bool _sameBox(Rect a, Rect b) =>
    (a.left - b.left).abs() < 0.01 &&
    (a.right - b.right).abs() < 0.01 &&
    (a.top - b.top).abs() < 0.01 &&
    (a.bottom - b.bottom).abs() < 0.01;

void main() {
  for (final carSize in [1.0, 0.5]) {
    test('the board draws skid marks at carSize $carSize: 0.3 by 0.16 tiles, times the size', () {
      final painter = RallyBoardPainter(
        view: RallyView(track: RallyTrack.loopA, time: 0, carSize: carSize, cars: const []),
        looks: const {},
        skids: const [RallySkid(_carX, _carY, 0)],
      );
      final canvas = _PathCanvas();
      painter.paint(canvas, _size);
      final want = _boxOf(painter.stageFor(_size), 0.15 * carSize, 0.08 * carSize);
      final skidColor = rallySkidColor().toARGB32();
      final boxes = [
        for (final p in canvas.paths)
          if (p.color == skidColor) p.path.getBounds(),
      ];
      expect(boxes.any((b) => _sameBox(b, want)), isTrue, reason: 'no skid path has the box $want; got $boxes');
    });

    test('spark centres at carSize $carSize: back, side and height offsets times the size', () {
      final stage = RallyStage.fit(_size);
      final canvas = _PathCanvas();
      paintRallyTrack(canvas, stage, RallyTrack.loopA, cars: [_driftingCar()], carSize: carSize);
      final sparks = [
        for (final p in canvas.paths)
          if (p.color == rallySparkTier1.toARGB32()) p.path,
      ];
      expect(sparks, hasLength(1));
      final centres = [for (final m in sparks.single.computeMetrics()) m.extractPath(0, m.length).getBounds().center];
      expect(centres, hasLength(4));
      for (var k = 0; k < 4; k++) {
        final age = k / 4;
        final back = (0.3 + age * 0.45) * carSize;
        final side = (k.isEven ? -1 : 1) * (0.08 + 0.04 * k) * carSize;
        final want = stage.project(_carX - back, _carY + side, (0.02 + age * 0.12) * carSize);
        expect(centres[k].dx, closeTo(want.dx, 0.6), reason: 'spark $k x');
        expect(centres[k].dy, closeTo(want.dy, 0.6), reason: 'spark $k y');
      }
    });
  }
}
