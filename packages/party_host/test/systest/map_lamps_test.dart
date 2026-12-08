import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_life_lamps.dart';
import 'package:party_host/src/city/art/city_life_painter.dart';
import 'package:party_host/src/city/art/city_overlay_painter.dart';
import 'package:party_host/src/city/stop_cards.dart' show stopBuildId;
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:party_host/src/providers.dart';

import 'maphome_tv_support.dart';
import 'systest_support.dart';

/// S-map-lamps (docs/test/system-test-plan.md): a City Rush night with the map life on. A stop's reveal builds a road
/// tile, and the street lamp beside it goes from dark to lit with a flare, then a steady glow. Unbuilt lamps stay dark.
void main() {
  systestWidgets('S-map-lamps: the lamp beside a freshly built road tile flares, then glows; unbuilt lamps stay dark', (
    tester,
  ) async {
    final rig = await openTv(tester, 3, overrides: [cityLifeProvider.overrideWithValue(true)]);

    List<CityLifePainter> lives() => tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((paint) => paint.painter)
        .whereType<CityLifePainter>()
        .toList();

    List<CityOverlayPainter> overlays() => tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((paint) => paint.painter)
        .whereType<CityOverlayPainter>()
        .toList();

    // Never pumpAndSettle with the life on: the clock never stops.
    Future<void> run(int ms) async {
      for (var t = 0; t < ms; t += 50) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    Set<String> litOf(CityLifePainter life) => {
      for (final spot in cityLampSpots())
        if ((life.built[spot.roadId] ?? 0) > spot.tileIndex) cityLampKey(spot.roadId, spot.tileIndex),
    };

    await run(500);
    final first = lives().single;
    expect(first.clock, isNotNull, reason: 'the map clock runs on map home');
    expect(litOf(first), isEmpty, reason: 'nothing is built yet: every lamp is dark');
    expect(first.litSince, isEmpty);

    // The seat that builds, and the road its token stands on.
    final seats = rig.seats;
    final building = seats.first;
    final roadId = overlays().single.scene.tokens.firstWhere((token) => token.playerId == building).roadId;
    final roadLamps = cityLampSpots().where((spot) => spot.roadId == roadId).toList();
    expect(roadLamps.any((spot) => spot.tileIndex == 0), isTrue, reason: 'the first tile of $roadId has a lamp');
    final firstLamp = cityLampKey(roadId, 0);

    // Game 1: the building seat lays its first road tile, which the stop's reveal shows.
    await playGame(rig, 1);
    final stopRound = rig.container.read(cityStopProvider)!.controller.round!;
    final picks = {...everyoneSaves(rig), building: stopBuildId};
    for (final id in seats) {
      await rig.pickCard(id, 1, picks[id]!);
    }
    await rig.t.until(() => stopRound.lockedIds.length == seats.length);
    stopRound.close();
    await rig.t.until(() => rig.container.read(cityStopProvider)?.reveal != null);
    final reveals = rig.container.read(cityStopProvider)!.reveal!;
    for (final reveal in reveals) {
      rig.pay({reveal.playerId: reveal.saved ? rig.night.rules.saveBonus : -reveal.builds * rig.night.rules.tileCost});
    }

    // Watch every map on screen while the reveal plays: the lamp must turn lit with a flare start, and the glow the
    // painter would draw must climb above its resting width and then settle back to it.
    var flareSeen = false;
    var peak = 0.0;
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      for (final life in lives()) {
        final since = life.litSince[firstLamp];
        if (since != null && life.clock != null) {
          flareSeen = true;
          final glow = cityLampGlow(t: life.clock!.value, litSince: since, seed: citySeatOf(roadId) * 3);
          if (glow.diameterTiles > peak) peak = glow.diameterTiles;
        }
      }
    }
    rig.scheduler.fires.last();
    await rig.t.until(() => rig.container.read(cityStopProvider) == null);
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      for (final life in lives()) {
        final since = life.litSince[firstLamp];
        if (since != null && life.clock != null) {
          flareSeen = true;
          final glow = cityLampGlow(t: life.clock!.value, litSince: since, seed: citySeatOf(roadId) * 3);
          if (glow.diameterTiles > peak) peak = glow.diameterTiles;
        }
      }
    }
    expect(flareSeen, isTrue, reason: 'the lamp beside the built tile turned lit while a map was watching');
    expect(peak, greaterThan(cityLampSteadyTiles * 1.3), reason: 'the flare rises well above the resting glow');

    // Back on map home, a few seconds later: the lamp is lit and glows steadily; every other lamp is dark.
    await run(3000);
    final back = lives().single;
    expect(back.clock, isNotNull);
    final lit = litOf(back);
    expect(lit, contains(firstLamp), reason: 'the lamp beside the built tile is lit on map home');
    expect(lit.length, lessThanOrEqualTo(roadLamps.length), reason: 'only the building road has lit lamps');
    for (final key in lit) {
      expect(key, startsWith('$roadId:'), reason: 'an unbuilt road\'s lamp stays dark');
    }
    final since = back.litSince[firstLamp];
    final glow = cityLampGlow(t: back.clock!.value, litSince: since, seed: citySeatOf(roadId) * 3);
    expect(glow.diameterTiles, inInclusiveRange(cityLampSteadyTiles * 0.95, cityLampSteadyTiles * 1.05));
    expect(tester.takeException(), isNull);
  });
}
