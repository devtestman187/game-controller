import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:rally_game/rally_game.dart';

/// The Wind-Up Rally board uses the City Rush projection (same 2:1 isometric tile), so the two TV boards read alike.
/// Expected values are the shared design numbers written out: a tile is 129.5 design units wide.
void main() {
  test('the tile width in design units is the same, 129.5', () {
    expect(rallyTileUnits, 129.5);
    expect(cityTileUnits, 129.5);
    expect(rallyTileUnits, cityTileUnits);
  });

  for (final size in const [Size(1920, 1080), Size(1280, 800)]) {
    final name = '${size.width.toInt()}x${size.height.toInt()}';

    test('one tile steps the same way on screen at $name', () {
      final city = CityStage.fit(size);
      final rally = RallyStage.fit(size);
      final cityX = city.project(1, 0) - city.project(0, 0);
      final cityY = city.project(0, 1) - city.project(0, 0);
      final rallyX = rally.project(1, 0) - rally.project(0, 0);
      final rallyY = rally.project(0, 1) - rally.project(0, 0);
      expect(rallyX.dx, closeTo(cityX.dx, 1e-9), reason: 'x step, dx');
      expect(rallyX.dy, closeTo(cityX.dy, 1e-9), reason: 'x step, dy');
      expect(rallyY.dx, closeTo(cityY.dx, 1e-9), reason: 'y step, dx');
      expect(rallyY.dy, closeTo(cityY.dy, 1e-9), reason: 'y step, dy');
      expect(rally.tileWidth, closeTo(city.tileWidth, 1e-9));
    });
  }

  test('a 2:1 tile: the x step is half a tile across and a quarter down at 1920x1080', () {
    final rally = RallyStage.fit(const Size(1920, 1080));
    final step = rally.project(1, 0) - rally.project(0, 0);
    expect(step.dx, closeTo(64.75, 1e-9));
    expect(step.dy, closeTo(32.375, 1e-9));
  });
}
