// On-device check of the TV app and a whole City Rush night, run on the Android emulator:
//
//   cd tv_test_app
//   flutter test integration_test/city_night_emu_test.dart -d emulator-5554
//
// The first test boots the real app root and waits for the home screen. The second plays a five-game night on a TV
// host with five phones, drawing the scoreboard, with the Arena maps read from the app's own asset bundle (the
// device has no repo tree).
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:party_host/src/ui/rally_game_screen.dart';
import 'package:test_game/test_game.dart' show ArenaMapLibrary;

import '../../packages/party_host/test/support/host_harness.dart' as host;
import '../../packages/party_host/test/systest/city_rig.dart';
import '../test/support/pump_app.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the TV app boots to the home screen', (tester) async {
    await pumpApp(tester, settle: false);
    // The home screen's Play button. (The pairing panel's sim button is no marker: its label reads "Simulate
    // controller" until a sim exists, and only then "Add simulated controller", pairing_panel.dart:164.)
    final play = find.byKey(const Key('openPlay'));
    // Real timers: pump in 100 ms steps, for at most 20 s.
    for (var i = 0; i < 200 && play.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(play, findsOneWidget, reason: 'the home screen shows its Play button within 20 s');
    // ignore: avoid_print
    print('EMU BOOT home screen');
  });

  testWidgets('a City Rush night plays to the crown', (tester) async {
    // The maps come from the app's asset bundle, as the real TV app loads them.
    final maps = await tester.runAsync(ArenaMapLibrary.load);
    final seat = await playWholeNight(tester, 5, maps: maps, mount: true);
    // ignore: avoid_print
    print('EMU NIGHT crown $seat after 5 games');
  });

  testWidgets('a Wind-Up Rally round runs to its results', (tester) async {
    // The screen is mounted the way the host's own tests mount it. timerScale 0.1 shortens the hard stop to 15 s:
    // at the default 1.0 it is 150 s, which cannot finish inside the 30 s budget below.
    await host.pumpHost(tester, screen: const RallyGameScreen(laps: 3, timerScale: 0.1));
    await tester.tap(find.byKey(const Key('rallyStart')));
    await tester.pump();
    expect(find.byKey(const Key('rallyField')), findsOneWidget, reason: 'the race is on once the card starts');
    // Real timers: pump in 100 ms steps, for at most 30 s.
    final clock = Stopwatch()..start();
    for (var i = 0; i < 300 && find.byKey(const Key('rallyResults')).evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(const Key('rallyResults')), findsOneWidget, reason: 'the results card shows within 30 s');
    expect(find.byKey(const Key('winnerBanner')), findsOneWidget);
    expect(tester.takeException(), isNull);
    // ignore: avoid_print
    print('EMU RALLY results after ${clock.elapsedMilliseconds} ms');
  });
}
