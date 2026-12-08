import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_life_lamps.dart';
import 'package:party_host/src/city/art/city_life_plants.dart';
import 'package:party_host/src/city/art/city_props.dart';
import 'package:party_host/src/city/rules.dart';

import 'city/art/city_art_support.dart';

/// The plants of the map life (maplife2 slice 2): the 18 trees leave the static layer for the life layer, where the
/// crown sways; about 20 bushes stand in open cells and sway smaller and faster; both are drawn back to front.

CityLayout _layout() => CityLayout.compute(size: tvSize, board: standardBoard(), rules: CityRules.standard);

/// The design stage at 1920x1080, where one design unit is one pixel.
final _stage = CityStage.fit(tvSize);

/// The sway bounds from the plan: the crown moves by up to about 3 px; a bush by less than half of that.
const _treeMaxPx = 3.0;
const _bushMaxPx = 1.5;

/// The plan's periods: a tree takes 3 to 5 s to swing there and back, so its first zero crossing after 0 comes
/// between 1.5 and 2.5 s; a bush is faster, under 1.5 s.
const _treeHalfMin = 1.5;
const _treeHalfMax = 2.5;
const _bushHalfMax = 1.5;

/// The first time after 0 that [f] changes sign, sampled every 10 ms up to 10 s.
double _firstCrossing(double Function(double t) f) {
  var last = f(0.01);
  for (var ms = 20; ms <= 10000; ms += 10) {
    final now = f(ms / 1000);
    if (last.sign != now.sign && now != 0) return ms / 1000;
    last = now;
  }
  return double.infinity;
}

/// Whether [cell] is open ground: on the board and not a road, district, Plaza, tree or open-centre cell.
bool _isOpen(CityCell cell) {
  if (cell.gx < 0 || cell.gy < 0 || cell.gx >= cityGridSide || cell.gy >= cityGridSide) return false;
  if (isCityPlazaCell(cell)) return false;
  if (cityRoadCells.values.any((road) => road.contains(cell))) return false;
  for (final block in cityDistrictBlocks.values) {
    if (cell.gx >= block.gx && cell.gx < block.gx + 2 && cell.gy >= block.gy && cell.gy < block.gy + 2) return false;
  }
  if (cell.gx >= 4 && cell.gx <= 8 && cell.gy >= 4 && cell.gy <= 8) return false;
  return !cityTreeCells().contains(cell);
}

/// The Plaza as the static layer draws it, from the design numbers: the 3x3 diamond with its 9-unit slab below,
/// and the fountain (84 wide ring, a 36-unit pillar and a 16-unit star) on the middle tile.
ui.Path _plazaPath() {
  const slab = 0.07 * cityTileUnits;
  final top = _stage.project(5, 5);
  final right = _stage.project(8, 5);
  final bottom = _stage.project(8, 8);
  final left = _stage.project(5, 8);
  const down = ui.Offset(0, slab);
  final hull = ui.Path()..addPolygon([top, right, right + down, bottom + down, left + down, left], true);
  final c = _stage.centreOf((gx: 6, gy: 6));
  final fountain = ui.Path()..addRect(ui.Rect.fromLTRB(c.dx - 42, c.dy - 52, c.dx + 42, c.dy + 21));
  return ui.Path.combine(ui.PathOperation.union, hull, fountain);
}

/// Whether a tree on [cell], with its crown swaying by up to [_treeMaxPx], could touch the Plaza: sampled points of
/// the crown's disc (radius 12 plus the sway and the outline) and the trunk's 4-unit line.
bool _touchesPlaza(CityCell cell, ui.Path plaza) {
  final base = _stage.centreOf(cell);
  final crown = _stage.project(cell.gx + 0.5, cell.gy + 0.5, 0.45);
  const reach = 12.0 + _treeMaxPx + 1.0;
  for (var k = 0; k <= 8; k++) {
    final centre = ui.Offset.lerp(base, crown, k / 8)!;
    final radius = k == 8 ? reach : 3.0;
    for (var a = 0; a < 16; a++) {
      final angle = a * 3.141592653589793 / 8;
      final p = centre + ui.Offset.fromDirection(angle, radius);
      if (plaza.contains(p)) return true;
    }
    if (plaza.contains(centre)) return true;
  }
  return false;
}

void main() {
  group('the shared breeze', () {
    test('is 0 at t = 0 for every seed and stays within -1 and 1', () {
      for (var seed = 0; seed < 60; seed++) {
        expect(cityBreeze(0, seed), 0, reason: 'seed $seed');
        for (var ms = 0; ms < 20000; ms += 70) {
          expect(cityBreeze(ms / 1000, seed).abs(), lessThanOrEqualTo(1.0), reason: 'seed $seed at $ms ms');
        }
      }
    });

    test('has a period of 3 to 5 s by default, so the first zero crossing is at 1.5 to 2.5 s', () {
      for (var seed = 0; seed < 40; seed++) {
        final half = _firstCrossing((t) => cityBreeze(t, seed));
        expect(half, inInclusiveRange(_treeHalfMin, _treeHalfMax), reason: 'seed $seed');
      }
    });

    test('is not the same swing for every seed', () {
      final at = {for (var seed = 0; seed < 20; seed++) cityBreeze(1.3, seed).toStringAsFixed(4)};
      expect(at.length, greaterThan(10));
    });
  });

  group('tree sway', () {
    test('is 0 at t = 0, so the still frame is the tree at rest', () {
      for (var i = 0; i < cityTreeCells().length; i++) {
        expect(cityTreeSway(0, i), ui.Offset.zero, reason: 'tree $i');
      }
    });

    test('stays within about 3 px, reaches over 1.5 px for some tree, and has a 3 to 5 s period', () {
      var widest = 0.0;
      for (var i = 0; i < cityTreeCells().length; i++) {
        for (var ms = 0; ms < 20000; ms += 50) {
          final shift = cityTreeSway(ms / 1000, i);
          expect(shift.distance, lessThanOrEqualTo(_treeMaxPx + 1e-9), reason: 'tree $i at $ms ms');
          if (shift.distance > widest) widest = shift.distance;
        }
        final half = _firstCrossing((t) => cityTreeSway(t, i).dx);
        expect(half, inInclusiveRange(_treeHalfMin, _treeHalfMax), reason: 'tree $i');
      }
      expect(widest, greaterThan(1.5));
    });
  });

  group('bushes', () {
    test('there are 20, one or two to a cell, and the list is the same on every call', () {
      final bushes = cityBushes();
      expect(bushes, hasLength(20));
      expect(cityBushes(), equals(bushes));
      final perCell = <CityCell, int>{};
      for (final bush in bushes) {
        perCell.update(bush.cell, (n) => n + 1, ifAbsent: () => 1);
      }
      expect(perCell.values, everyElement(inInclusiveRange(1, 2)));
      expect(perCell.length, greaterThanOrEqualTo(10));
    });

    test('stand only on open cells, never on a lamp spot, and inside their cell', () {
      final lampCells = {
        for (final spot in cityLampSpots()) ...[spot.cell, spot.open],
      };
      for (final bush in cityBushes()) {
        expect(_isOpen(bush.cell), isTrue, reason: 'bush on ${bush.cell}');
        expect(lampCells, isNot(contains(bush.cell)), reason: 'bush on a lamp spot ${bush.cell}');
        expect(bush.gx, inInclusiveRange(bush.cell.gx, bush.cell.gx + 1));
        expect(bush.gy, inInclusiveRange(bush.cell.gy, bush.cell.gy + 1));
        expect(bush.kind, CityPlantKind.bush);
      }
    });

    test('sway is 0 at t = 0, within 1.5 px, and faster than a tree (first zero crossing under 1.5 s)', () {
      var widest = 0.0;
      for (var i = 0; i < 20; i++) {
        expect(cityBushSway(0, i), ui.Offset.zero, reason: 'bush $i');
        for (var ms = 0; ms < 20000; ms += 25) {
          final shift = cityBushSway(ms / 1000, i);
          expect(shift.distance, lessThanOrEqualTo(_bushMaxPx + 1e-9), reason: 'bush $i at $ms ms');
          if (shift.distance > widest) widest = shift.distance;
        }
        expect(_firstCrossing((t) => cityBushSway(t, i).dx), lessThan(_bushHalfMax), reason: 'bush $i');
      }
      expect(widest, greaterThan(0.3));
    });
  });

  group('depth order', () {
    test('every tree and bush is in one list, sorted back to front by gx + gy', () {
      final plants = cityPlants();
      expect(plants.where((p) => p.kind == CityPlantKind.tree), hasLength(18));
      expect(plants.where((p) => p.kind == CityPlantKind.bush), hasLength(20));
      for (var i = 1; i < plants.length; i++) {
        expect(plants[i].gx + plants[i].gy, greaterThanOrEqualTo(plants[i - 1].gx + plants[i - 1].gy), reason: 'at $i');
      }
    });

    test('the frame keeps that order', () {
      final depths = [for (final s in cityPlantFrame(3.3, _layout())) s.plant.gx + s.plant.gy];
      expect(depths, orderedEquals([...depths]..sort()));
    });
  });

  group('the still frame', () {
    test('draws each tree where the static layer drew it: trunk foot at the cell centre, crown 0.45 tile up', () {
      final stage = _layout().stage;
      final frame = cityPlantFrame(0, _layout());
      final trees = {for (final s in frame.where((s) => s.plant.kind == CityPlantKind.tree)) s.plant.cell: s};
      for (final cell in cityLifeTreeCells()) {
        final shape = trees[cell];
        expect(shape, isNotNull, reason: 'tree on $cell');
        expect(shape!.base, stage.centreOf(cell));
        expect(shape.crown, stage.project(cell.gx + 0.5, cell.gy + 0.5, 0.45));
        expect(shape.shift, ui.Offset.zero);
      }
      expect(trees.length, cityLifeTreeCells().length);
    });

    test('the crown moves later: every life tree is off its rest position by 1.0 s', () {
      final stage = _layout().stage;
      for (final shape in cityPlantFrame(1.0, _layout()).where((s) => s.plant.kind == CityPlantKind.tree)) {
        final rest = stage.project(shape.plant.gx, shape.plant.gy, 0.45);
        expect(shape.crown, isNot(rest), reason: 'tree on ${shape.plant.cell}');
        expect(shape.base, stage.project(shape.plant.gx, shape.plant.gy), reason: 'the trunk foot stays');
      }
    });
  });

  group('trees that keep their static place', () {
    test('every tree is in the life layer or the static layer, never both and never neither', () {
      final all = cityTreeCells();
      final life = cityLifeTreeCells();
      final fixed = cityStaticTreeCells();
      expect({...life, ...fixed}, equals(all.toSet()));
      expect(life.toSet().intersection(fixed.toSet()), isEmpty);
    });

    test('a tree stays static exactly when its swaying crown or trunk could reach the Plaza it was drawn under', () {
      // Houses are painted before every tree in the static layer, so a moved tree covers no house it did not cover
      // before. The Plaza was painted after the trees, so a tree that touches it would cover it once it moved.
      final plaza = _plazaPath();
      final touching = [
        for (final cell in cityTreeCells())
          if (_touchesPlaza(cell, plaza)) cell,
      ];
      expect(cityStaticTreeCells(), unorderedEquals(touching));
    });
  });
}
