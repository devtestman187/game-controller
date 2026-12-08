import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_overlay_painter.dart';
import 'package:party_host/src/city/stop_cards.dart' show stopBuildId;
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:party_host/src/providers.dart';
import 'package:toy_look/toy_look.dart';

import 'maphome_tv_support.dart';
import 'systest_support.dart';

/// S-map-life (docs/test/system-test-plan.md): a City Rush night with the map life on. The map's clock runs on the
/// map, and a character whose token climbed a tile in a stop's reveal cheers.
void main() {
  systestWidgets('S-map-life: a stop flow finishes and returns to a living map, the built character cheers', (
    tester,
  ) async {
    final rig = await openTv(tester, 3, overrides: [cityLifeProvider.overrideWithValue(true)]);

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

    await run(500);
    final first = overlays().single;
    expect(first.clock, isNotNull, reason: 'the map clock runs on map home');
    final before = first.clock!.value;
    await run(500);
    expect(overlays().single.clock!.value, greaterThan(before), reason: 'the map clock advances on the map');
    expect(first.happySince, isEmpty, reason: 'nobody has built yet');

    // Game 1: the first seat's first tile lays, which leaves its token on tile 0. Game 2: its second tile moves the
    // token up to tile 1, which the stop's reveal shows.
    final seats = rig.seats;
    final building = seats.first;
    await playGame(rig, 1);
    await rig.finishStop(1, picks: {...everyoneSaves(rig), building: stopBuildId});
    await playGame(rig, 2);
    final stopRound = rig.container.read(cityStopProvider)!.controller.round!;
    final picks = {...everyoneSaves(rig), building: stopBuildId};
    for (final id in seats) {
      await rig.pickCard(id, 2, picks[id]!);
    }
    await rig.t.until(() => stopRound.lockedIds.length == seats.length);
    stopRound.close();
    await rig.t.until(() => rig.container.read(cityStopProvider)?.reveal != null);
    final reveals = rig.container.read(cityStopProvider)!.reveal!;
    for (final reveal in reveals) {
      rig.pay({reveal.playerId: reveal.saved ? rig.night.rules.saveBonus : -reveal.builds * rig.night.rules.tileCost});
    }

    var cheered = false;
    var clockRan = false;
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      for (final painter in overlays()) {
        if (painter.clock != null) clockRan = true;
        for (final token in painter.scene.tokens) {
          if (token.playerId == building && painter.lookOf(token).face == ToyFace.happy) cheered = true;
        }
      }
    }
    expect(clockRan, isTrue, reason: 'the reveal map has a running clock');
    expect(cheered, isTrue, reason: 'the character whose tile was built showed the happy face');

    rig.scheduler.fires.last();
    await rig.t.until(() => rig.container.read(cityStopProvider) == null);
    await run(400);
    final back = overlays().single;
    expect(back.clock, isNotNull, reason: 'back on map home the clock runs');
    expect(back.clock!.value, greaterThan(0), reason: 'and it has started');
    await run(500);
    expect(back.scene.tokens, hasLength(3), reason: 'every character is on the map');
    expect(back.lookOf(back.scene.tokens.first).face, isNot(ToyFace.happy), reason: 'the cheer is over on return');
  });
}
