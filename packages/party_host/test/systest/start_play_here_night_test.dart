import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/ui/night_vote_screen.dart';

import '../support/host_harness.dart';
import '../support/lobby_harness.dart';
import '../support/night_harness.dart';
import 'opening_support.dart';

/// S-play-here-night (docs/test/system-test-plan.md, startseq cases): Play here on a host opens the map lobby when City
/// Rush is saved or nothing is, and the night card when City Rush is saved off. The lobby is the host's first route.
/// What party_host can drive is here; the controller app's two taps from Home are slice 4c's.
const _cityOff = NightSettings();

List<String> _lobbyTokenIds(WidgetTester tester) => [
  for (final token in tester.widget<CityMapView>(find.byKey(const Key('lobbyMap'))).snapshot.tokens) token.playerId,
];

String _code(WidgetTester tester) => appContainer(tester).read(hostStateProvider).host.pairingCode;

void main() {
  testWidgets('S-play-here-night: Play here with City Rush saved opens the lobby and 3 joining players appear', (
    tester,
  ) async {
    final fake = await pumpLobby(tester, players: 0, saved: cityRushNight);
    expect(find.byKey(lobbyKey), findsOneWidget, reason: 'City Rush saved opens the map lobby');
    expect(find.byType(NightStartScreen), findsNothing);
    expect(_lobbyTokenIds(tester), isEmpty, reason: 'nobody has joined');

    await joinPhones(tester, fake, 3);
    await tester.pump(const Duration(milliseconds: 600));

    expect(_lobbyTokenIds(tester), ['p1', 'p2', 'p3'], reason: 'one token per joined player, in seat order');
    expect(find.byKey(lobbyPlayersKey), findsOneWidget);
    expect(find.byKey(const Key('nightStartCode')), findsOneWidget, reason: 'the join code stands on the map');
    final footer = tester.getRect(find.byKey(const Key('hostFrameFooterBand')));
    final left = tester.getRect(find.byKey(lobbyOtherGamesKey)).left;
    final right = tester.getRect(find.byKey(lobbyStartKey)).right;
    expect(
      right - left,
      lessThanOrEqualTo(640),
      reason: 'the three buttons stay out of the corner (frame px: 640 wide)',
    );
    expect(footer.right, greaterThanOrEqualTo(right));
  });

  testWidgets('S-play-here-night: the Settings round trip keeps the session, the code and the players', (tester) async {
    await pumpLobby(tester, saved: cityRushNight);
    final code = _code(tester);
    expect(_lobbyTokenIds(tester), ['p1', 'p2', 'p3']);

    await tapVisible(tester, find.byKey(lobbySettingsKey));
    await tester.pumpAndSettle();
    expect(find.byType(NightSetupScreen), findsOneWidget, reason: 'Settings pushes today\'s setup screen');
    await tapVisible(tester, find.byKey(const Key('setupDone')));
    await tester.pumpAndSettle();

    expect(find.byKey(lobbyKey), findsOneWidget, reason: 'back on the lobby');
    expect(_code(tester), code, reason: 'the join code is the same');
    expect(_lobbyTokenIds(tester), ['p1', 'p2', 'p3'], reason: 'the same three players');
  });

  testWidgets('S-play-here-night: toggling City Rush in Settings swaps the body in place, both ways, 3 players', (
    tester,
  ) async {
    await pumpLobby(tester, saved: cityRushNight);
    final code = _code(tester);

    await tapVisible(tester, find.byKey(lobbySettingsKey));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byKey(const Key('setupNightType-quick')));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byKey(const Key('setupDone')));
    await tester.pumpAndSettle();
    expect(find.byKey(lobbyKey), findsNothing, reason: 'City Rush off: the night card');
    expect(find.byType(NightStartScreen), findsOneWidget);
    expect(_code(tester), code);
    expect(appContainer(tester).read(gamePlayersProvider), hasLength(3));

    await tapVisible(tester, find.byKey(const Key('nightSetup')));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byKey(const Key('setupNightType-cityRush')));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byKey(const Key('setupDone')));
    await tester.pumpAndSettle();
    expect(find.byKey(lobbyKey), findsOneWidget, reason: 'City Rush on again: the lobby');
    expect(find.byType(NightStartScreen), findsNothing);
    expect(_code(tester), code);
    expect(_lobbyTokenIds(tester), ['p1', 'p2', 'p3']);
  });

  testWidgets('S-play-here-night: Start night, then the vote, the opening, Skip, then the first stop', (tester) async {
    await pumpLobby(tester, saved: voteNight, overrides: [noVotes()]);
    await tapVisible(tester, find.byKey(lobbyStartKey));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(NightVoteScreen), findsOneWidget, reason: 'with Vote as picker the vote comes first');
    expect(openingScreen, findsNothing);

    await elapseS(tester, nightVoteShowResultS + 1);
    expect(await waitForOpening(tester, maxS: 10), isTrue, reason: 'after the vote the City Rush opening shows');
    await elapseS(tester, 5);
    expect(find.byType(GameScreen), findsNothing, reason: 'the first stop waits for the opening');

    await tapSkip(tester);
    expectGameOneOpen(tester);
    expectNightKept(tester);
  });

  testWidgets('S-play-here-night: with City Rush off, Play here shows the night card', (tester) async {
    await pumpLobby(tester, saved: _cityOff);
    expect(find.byType(NightStartScreen), findsOneWidget);
    expect(find.byKey(lobbyKey), findsNothing);
  });

  testWidgets('S-play-here-night: with a running night, Play here shows that night\'s map', (tester) async {
    await pumpLobby(tester, saved: cityRushNight, open: false);
    final container = appContainer(tester);
    container.read(partyNightProvider.notifier)
      ..start(length: NightLength.five, awards: threeAwards)
      ..recordRound(roundResult(points: {'p1': 3, 'p2': 2, 'p3': 1}, winners: {'p1'}));
    expect(container.read(cityNightProvider), isNotNull);
    await tapVisible(tester, find.byKey(const Key('openPlay')));
    await tester.pumpAndSettle();

    expect(find.byKey(lobbyKey), findsNothing);
    expect(find.byKey(const Key('nightMapHome')), findsOneWidget, reason: 'the running City Rush night\'s map');
  });

  test('S-play-here-night: 2 host taps from Home reach the opening', () {}, skip: 'startseq slice 4c (controller app)');
}
