// On-device check of the phone host's Play here night, run on the Android emulator:
//
//   cd controller_app
//   flutter test integration_test/play_here_night_emu_test.dart -d emulator-5554
//
// A fresh install (nothing saved) takes the first-run route: City Rush on, the map lobby. One phone joins over a real
// socket on 127.0.0.1, Start night shows the opening, and Skip reaches the first stop.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:party_host/party_host.dart' as party;

import '../../packages/party_host/test/systest/opening_support.dart';
import '../test/support/host_app.dart';
import '../test/support/pump_app.dart';

void main() {
  // First, before any helper: host_app.dart's loadPuzzles would otherwise create the plain test binding.
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(loadPuzzles);
  setUp(() {
    // The test binding blocks real WebSockets; the phone below joins over one (host_app.dart joinPhone).
    HttpOverrides.global = null;
  });

  testWidgets('EMU play here: a fresh install hosts, one phone joins, Start night reaches the first stop', (
    tester,
  ) async {
    // Fresh install: nothing saved, so the first-run route shows the map lobby.
    await pumpHostApp(tester);
    var hostTaps = 0;
    Future<void> hostTap(Key key) async {
      hostTaps++;
      await tester.tap(find.byKey(key));
    }

    // Home: the "Host a game" button opens the start sheet. It is part of Home, not one of the host's two taps.
    await tester.tap(find.byKey(const Key('hostGame')));
    await settle(tester);

    // Host tap 1: Play here ("Show on this device") in the start sheet.
    await hostTap(const Key('hostOnDevice'));
    await settle(tester);
    // The first host's consent prompt is answered by the player; it is not a host tap.
    await answerConsent(tester);
    final host = hostOf(tester);
    await until(tester, () => host.started, () => 'The host did not start');
    await settle(tester);
    expect(
      find.byKey(const Key('nightLobby')),
      findsOneWidget,
      reason: 'a fresh install (City Rush on by the first-run default): Play here opens the map lobby',
    );

    // A phone joins (the phone's tap, not the host's). Show on this device has no own player, so Start needs a joined one.
    final p1 = await joinPhone(tester, host, 'p1');
    await settle(tester);
    expect(
      tester.widget<party.HostButton>(find.byKey(const Key('lobbyStart'))).onPressed,
      isNotNull,
      reason: 'one phone joined: Start is enabled',
    );
    final players = hostContainer(tester).read(party.gamePlayersProvider).length;
    // ignore: avoid_print
    print('EMU PHONE lobby players=$players');

    // Host tap 2: Start night in the lobby. The opening shows before the first round opens.
    await hostTap(const Key('lobbyStart'));
    expect(await waitForOpening(tester, maxS: 10), isTrue, reason: 'Start night shows the opening (Key openingScreen)');
    // ignore: avoid_print
    print('EMU PHONE opening');

    // Skip the opening: the first stop opens and the opening is gone. A fresh install's first stop can be a puzzle stop
    // or the Bumper Round's GameScreen, so poll for either (at most 10 s, 100 ms steps).
    expect(find.byType(party.GameScreen), findsNothing, reason: 'the first stop waits for the opening');
    await tapSkip(tester);
    var firstStop = '';
    for (var i = 0; i < 100 && firstStop.isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      final games = find.byType(party.GameScreen).evaluate().length;
      final puzzles = find.byType(party.PuzzleScreen).evaluate().length;
      if (openingScreen.evaluate().isEmpty && games + puzzles == 1) {
        firstStop = games == 1 ? 'GameScreen' : 'PuzzleScreen';
      }
    }
    expect(firstStop, isNotEmpty, reason: 'Skip opens the first stop: a GameScreen or a PuzzleScreen');
    // ignore: avoid_print
    print('EMU PHONE first stop $firstStop');

    expect(
      hostTaps,
      2,
      reason: 'counted: Play here and Start night (Home\'s Host a game button is not counted, nor the phone\'s join)',
    );
    await tester.runAsync(p1.dispose);
    await tester.runAsync(host.dispose);
  });
}
