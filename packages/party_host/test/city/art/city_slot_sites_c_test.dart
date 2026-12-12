import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/city/city_snapshot.dart';
import 'package:party_host/src/night/opening_plan.dart';
import 'package:party_host/src/night/variant.dart';
import 'package:party_host/src/ui/opening_beats.dart';
import 'package:party_host/src/ui/opening_bolts_map.dart';

import '../../support/all_looks.dart';
import '../../support/toy_fonts.dart';

/// Two players, standard rules, the opening's plan for a short Shape Race game 1.
OpeningPlan _planFor(CityNight night) =>
    OpeningPlan.from(night: night, kids: false, long: true, gameOne: VariantGame.shapeRace);

void main() {
  setUpAll(loadLookFonts);

  // p1 wears colour slot 4 (1 to 6); p2 has no character, so its answer is null.
  int? slotOf(String id) => id == 'p1' ? 4 : null;

  testWidgets('OpeningBoltsMap passes its slotOf to the map it draws', (tester) async {
    final night = CityNight.start(playerIds: const ['p1', 'p2']);
    await pumpHostLook(
      tester,
      HostLook.tv,
      framed: true,
      screen: OpeningBoltsMap(
        plan: _planFor(night),
        phone: false,
        snapshot: citySnapshot(night),
        colorOf: (id) => Colors.red,
        slotOf: slotOf,
      ),
    );
    await tester.pump();
    final map = tester.widget<CityMapView>(find.byType(CityMapView));
    expect(map.slotOf, isNotNull, reason: 'the Bolts map hands its slot lookup to the map');
    expect(map.slotOf!('p1'), 4, reason: 'p1 chose colour slot 4');
    expect(map.slotOf!('p2'), isNull, reason: 'p2 chose no character, so the seat decides');
  });

  testWidgets('OpeningMapBeat passes its slotOf to the map it draws', (tester) async {
    final night = CityNight.start(playerIds: const ['p1', 'p2']);
    await pumpHostLook(
      tester,
      HostLook.tv,
      framed: true,
      screen: OpeningMapBeat(
        plan: _planFor(night),
        snapshot: citySnapshot(night),
        beat: 0,
        beatMs: 0,
        phone: false,
        nameOf: (id) => id,
        colorOf: (id) => Colors.red,
        slotOf: slotOf,
      ),
    );
    await tester.pump();
    final map = tester.widget<CityMapView>(find.byType(CityMapView));
    expect(map.slotOf, isNotNull, reason: 'the opening beat hands its slot lookup to the map');
    expect(map.slotOf!('p1'), 4, reason: 'p1 chose colour slot 4');
    expect(map.slotOf!('p2'), isNull, reason: 'p2 chose no character, so the seat decides');
  });
}
