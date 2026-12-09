import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/ui/night/night_home_route.dart';

import '../../support/lobby_harness.dart';
import '../../support/night_harness.dart';

/// startseq slice 4a: the host's first route picks its body from three facts: whether a night is running with a round
/// recorded, whether night settings are saved, and the saved City Rush value.
void main() {
  group('nightHomeChoice', () {
    test('a running night shows its scoreboard or map, whatever is saved', () {
      expect(nightHomeChoice(running: true, saved: true, cityRush: false), NightHomeChoice.scoreboard);
      expect(nightHomeChoice(running: true, saved: false, cityRush: false), NightHomeChoice.scoreboard);
    });

    test('saved with City Rush on shows the lobby', () {
      expect(nightHomeChoice(running: false, saved: true, cityRush: true), NightHomeChoice.lobby);
    });

    test('nothing saved shows the lobby', () {
      expect(nightHomeChoice(running: false, saved: false, cityRush: false), NightHomeChoice.lobby);
    });

    test('saved with City Rush off shows the night card', () {
      expect(nightHomeChoice(running: false, saved: true, cityRush: false), NightHomeChoice.card);
    });
  });

  group('Start night', () {
    bool isOff(WidgetTester tester) => tester.widget<HostButton>(find.byKey(lobbyStartKey)).onPressed == null;

    testWidgets('is off with 0 players', (tester) async {
      await pumpLobby(tester, players: 0);
      expect(find.byKey(lobbyKey), findsOneWidget);
      expect(isOff(tester), isTrue);
    });

    testWidgets('is on with 1 player', (tester) async {
      await pumpLobby(tester, players: 1);
      expect(isOff(tester), isFalse);
    });

    testWidgets('is on with 8 players', (tester) async {
      await pumpLobby(tester, players: 8);
      expect(isOff(tester), isFalse);
    });

    testWidgets('is off with 9 players', (tester) async {
      await pumpLobby(tester, players: 9);
      expect(isOff(tester), isTrue);
    });
  });

  group('first run', () {
    testWidgets('nothing saved opens the lobby with City Rush on and five rounds, and saves nothing', (tester) async {
      await pumpLobby(tester);
      expect(find.byKey(lobbyKey), findsOneWidget);
      final container = appContainer(tester);
      expect(container.read(nightSettingsProvider).cityRush, isTrue);
      expect(container.read(nightSettingsProvider).length.rounds, 5);
      expect(container.read(prefsProvider).containsKey('party_night_settings_v1'), isFalse);
    });
  });
}
