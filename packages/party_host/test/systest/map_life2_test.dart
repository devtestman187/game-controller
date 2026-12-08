import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_life_critters.dart';
import 'package:party_host/src/city/art/city_life_lamps.dart';
import 'package:party_host/src/city/art/city_life_painter.dart';
import 'package:party_host/src/city/art/city_life_plants.dart';
import 'package:party_host/src/city/art/city_overlay_painter.dart';
import 'package:party_host/src/city/art/city_props.dart';
import 'package:party_host/src/providers.dart';

import 'maphome_tv_support.dart';
import 'systest_support.dart';

/// How many 0.5 s samples the map's life is watched for: 60 s of pumped time.
const _samples = 120;
const _sampleMs = 500;

/// S-map-life2 (docs/test/system-test-plan.md): map home with the life on, sampled every 0.5 s over 60 s of pumped
/// time, and a stop flow that still finishes. Slice 1 holds the clock, the lamps and the stop flow; slice 2 adds the
/// trees' crowns that sway between samples; slice 3 adds that every critter stays in an open cell (a bird only while it is on the ground or low).
void main() {
  systestWidgets('S-map-life2: 60 s of life sampled every 0.5 s, and the stop flow still finishes', (tester) async {
    final rig = await openTv(tester, 3, overrides: [cityLifeProvider.overrideWithValue(true)]);

    CityLifePainter life() => tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((paint) => paint.painter)
        .whereType<CityLifePainter>()
        .single;

    // The stop flow first, as S-map-life does, so the minute that follows is a living map home after a stop.
    await playGame(rig, 1);
    await rig.finishStop(1, picks: everyoneSaves(rig));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    final back = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((paint) => paint.painter)
        .whereType<CityOverlayPainter>()
        .single;
    expect(back.clock, isNotNull, reason: 'back on map home the clock runs');

    // Never pumpAndSettle with the life on: the clock never stops.
    var last = life().clock!.value;
    final start = last;
    var warmest = 0.0;
    final crowns = <CityCell, Set<Offset>>{};
    var critters = 0;
    for (var sample = 0; sample < _samples; sample++) {
      await tester.pump(const Duration(milliseconds: _sampleMs));
      final painter = life();
      final clock = painter.clock;
      expect(clock, isNotNull, reason: 'the map clock runs on map home at sample $sample');
      expect(clock!.value, greaterThan(last), reason: 'time moves on at sample $sample');
      last = clock.value;
      // Every tree's crown, by its cell, as drawn at this sample.
      for (final shape in cityPlantFrame(clock.value, painter.layout)) {
        if (shape.plant.kind == CityPlantKind.tree) {
          crowns.putIfAbsent(shape.plant.cell, () => <Offset>{}).add(shape.crown);
        }
      }
      // Slice 3: every critter that is on the ground or low is in an open cell (not a road, district, Plaza, tree or
      // lamp spot).
      for (final critter in cityCritters(clock.value)) {
        if (critter.kind == CityCritterKind.bird && critter.height >= cityBirdLowTiles) continue;
        final cell = (gx: critter.gx.floor(), gy: critter.gy.floor());
        expect(_isOpen(cell), isTrue, reason: '${critter.kind} ${critter.index} on $cell at sample $sample');
        critters++;
      }
      for (final district in lifeFrame(clock.value, painter.layout).districts.values) {
        for (final window in district.windows) {
          if (window.warmth > warmest) warmest = window.warmth;
        }
      }
    }
    expect(last - start, greaterThanOrEqualTo(_samples * _sampleMs / 1000 - 0.5), reason: '60 s of pumped time');
    expect(warmest, greaterThan(0.3), reason: 'the windows lit up during the minute');
    // Slice 2: the trees sway. Crown positions differ between the 0.5 s samples: a crown is at a new place in most
    // samples (a sine only repeats a place twice a period, so well over half of the 120 are distinct).
    expect(crowns.length, cityTreeCells().length, reason: 'every tree is in the life layer');
    for (final entry in crowns.entries) {
      expect(entry.value.length, greaterThan(_samples ~/ 2), reason: 'the tree on ${entry.key} sways between samples');
    }
    expect(
      critters,
      greaterThanOrEqualTo(_samples * 4),
      reason: 'the rabbits and the cat were checked at every sample',
    );
    expect(tester.takeException(), isNull);
  });
}

/// An open grass cell, worked out here from the grid and not taken from the critters' own code.
bool _isOpen(CityCell cell) {
  if (cell.gx < 0 || cell.gy < 0 || cell.gx >= cityGridSide || cell.gy >= cityGridSide) return false;
  if (isCityPlazaCell(cell)) return false;
  if (cityRoadCells.values.any((road) => road.contains(cell))) return false;
  for (final block in cityDistrictBlocks.values) {
    if (cell.gx >= block.gx && cell.gx < block.gx + 2 && cell.gy >= block.gy && cell.gy < block.gy + 2) return false;
  }
  if (cityTreeCells().contains(cell)) return false;
  return !cityLampSpots().any((spot) => spot.cell == cell || spot.open == cell);
}
