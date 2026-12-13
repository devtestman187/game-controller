import 'dart:ui' show Offset, Rect, Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';

/// The content fit: the road, its curbs, the scenery and a car's headroom fill the screen below the
/// pill row, so the map is as large as it can be.
const _sizes = [Size(1920, 1080), Size(1280, 720), Size(2560, 1440)];

void main() {
  final track = RallyTrack.loopA;

  test('the pill row ends at 11.2% of the height (2% margin, 7.2% pill, 2% gap)', () {
    expect(rallyPillRowBottom(const Size(1920, 1080)), closeTo(120.96, 1e-9));
    expect(rallyPillRowBottom(const Size(1280, 720)), closeTo(80.64, 1e-9));
  });

  test(
    'the content box holds every road edge, curb, scenery footprint and the car headroom, plus a 0.25 tile margin',
    () {
      final box = rallyContentBox(track);
      final unit = RallyStage.fit(const Size(1920, 1080));
      final margin = 0.25 * rallyTileUnits;
      final edges = rallyRoadEdgePoints(track);
      for (final p in [...edges.left, ...edges.right]) {
        final low = unit.project(p.dx, p.dy);
        final high = unit.project(p.dx, p.dy, 0.5);
        expect(box.contains(low), isTrue, reason: 'road $p');
        expect(box.contains(high), isTrue, reason: 'headroom $p');
        expect(box.top, lessThanOrEqualTo(high.dy - margin + 1e-6));
      }
      for (final i in rallyScenery(track)) {
        for (final c in [
          unit.project(i.tx.toDouble(), i.ty.toDouble()),
          unit.project(i.tx + 1.0, i.ty.toDouble()),
          unit.project(i.tx.toDouble(), i.ty + 1.0),
          unit.project(i.tx + 1.0, i.ty + 1.0),
          unit.project(i.tx + 0.5, i.ty + 0.5, 0.5),
        ]) {
          expect(box.contains(c), isTrue, reason: '${i.kind} ${i.tx},${i.ty}');
        }
      }
      // Curbs sit past the road edge, and the margin is kept on the outer edge of the content.
      expect(box.left, lessThan(unit.project(edges.left.map((p) => p.dx).reduce((a, b) => a < b ? a : b), 0).dx));
    },
  );

  test('the content box is computed once per track', () {
    expect(identical(rallyContentBox(track), rallyContentBox(track)), isTrue);
  });

  for (final size in _sizes) {
    group('at ${size.width.toInt()}x${size.height.toInt()}', () {
      final stage = rallyFitTrack(size, track);
      final top = rallyPillRowBottom(size);
      final box = rallyContentBox(track);
      final onScreen = Rect.fromLTWH(
        stage.origin.dx + box.left * stage.unit,
        stage.origin.dy + box.top * stage.unit,
        box.width * stage.unit,
        box.height * stage.unit,
      );

      test('the content fills at least 96% of the limiting dimension below the pill row', () {
        final fillW = onScreen.width / size.width;
        final fillH = onScreen.height / (size.height - top);
        expect(fillW > fillH ? fillW : fillH, greaterThanOrEqualTo(0.96));
        expect(fillW, lessThanOrEqualTo(1 + 1e-9));
        expect(fillH, lessThanOrEqualTo(1 + 1e-9));
      });

      test('the content is centred in the space below the pill row', () {
        expect(onScreen.center.dx, closeTo(size.width / 2, 1e-6));
        expect(onScreen.center.dy, closeTo(top + (size.height - top) / 2, 1e-6));
      });

      test('no road point or car-headroom point is off screen or inside the pill row', () {
        final edges = rallyRoadEdgePoints(track);
        for (final p in [...edges.left, ...edges.right]) {
          for (final h in [0.0, 0.5]) {
            final s = stage.project(p.dx, p.dy, h);
            expect(s.dx, inInclusiveRange(0, size.width), reason: '$p $h');
            expect(s.dy, inInclusiveRange(top, size.height), reason: '$p $h');
          }
        }
      });

      test('the board is at least 1.3 times as wide as with the right band fit', () {
        final old = RallyStage.fit(size, rightBand: rallyHudBand(size));
        double width(RallyStage s) => s.project(14, 0).dx - s.project(0, 14).dx;
        expect(width(stage), greaterThanOrEqualTo(1.3 * width(old)));
      });
    });
  }

  test('fitBox centres a box in the room below a band, scaling by the tighter side', () {
    final stage = RallyStage.fitBox(const Size(1000, 600), const Rect.fromLTWH(100, 50, 400, 200), top: 100);
    // Room 1000 x 500: width gives 2.5, height gives 2.5; both tie.
    expect(stage.unit, closeTo(2.5, 1e-9));
    final centre = const Offset(300, 150) * stage.unit + stage.origin;
    expect(centre.dx, closeTo(500, 1e-9));
    expect(centre.dy, closeTo(350, 1e-9));
  });
}
