import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:party_host/src/providers.dart';

import 'maphome_tv_support.dart';
import 'systest_support.dart';

/// Reproduction, kept skipped until its cause is found: a stop flow that runs AFTER a minute of pumped map life never
/// locks the phones' picks (seen in the map life 2 work as a closed-subscription state error in CityStopPanel; that
/// error is only the teardown of the failed test, the panel is still mounted when the rig closes the container).
/// Measured: the same failure on the code before the map life 2 work, and with the life switched off, so it is neither
/// new nor caused by the life painter; it was also reproduced on the code at 9706f567 (the commit before this branch)
/// with the map life switched off. A 30 s pump passes, a 60 s pump fails, with the phones not away and their picks
/// sent. Remove [skip] to run it (about 50 s).
void main() {
  systestWidgets('a stop flow after 60 s of pumped map life finishes with no error', (tester) async {
    final rig = await openTv(tester, 3, overrides: [cityLifeProvider.overrideWithValue(true)]);

    // Never pumpAndSettle with the life on: the clock never stops.
    for (var ms = 0; ms < 60000; ms += 50) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    await playGame(rig, 1);
    await rig.finishStop(1, picks: everyoneSaves(rig));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(rig.container.read(cityStopProvider), isNull, reason: 'the stop flow finished');
    expect(tester.takeException(), isNull);
  }, skip: 'open: phones picks are not locked after 60 s of raw pumped time, with or without the life');
}
