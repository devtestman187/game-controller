import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/ui/night_vote_screen.dart';
import 'package:party_host/testing.dart';

import '../support/host_harness.dart';
import 'opening_support.dart';

/// opening1a system cases OP7-OP13 (docs/test/system-test-plan.md); OP1-OP6 are in opening_night_test.dart. The same
/// contract and rig: the real start card, the fake host's phones, fake time.
///
/// OP11 was a control; latejoin updated it: a phone joining during the opening enters at game 1. The others failed until the opening was wired in.
void main() {
  group('opening1a: music, away, picker and route cases', () {
    testWidgets('OP7: the lobby loop is silent, the City theme plays, and the lobby is back at the end', (
      tester,
    ) async {
      final rig = await openOpeningNight(tester);
      expect(sounds.loop, 'lobby', reason: 'the start card plays the lobby loop');
      await startAndSeeOpening(tester);
      await elapseS(tester, 2);

      expect(sounds.loop, isNull, reason: 'the lobby loop is silent during the opening');
      expect(rig.backend.starts, isNotEmpty, reason: 'the City theme starts');

      await nextThroughCards(tester);
      expectGameOneOpen(tester);
      // Hold count back to its value before the opening: backing out to the start card hears the lobby again.
      await backOutToStartCard(tester);
      expect(sounds.loop, 'lobby', reason: 'no silence hold is left behind by the opening');
    });

    testWidgets('OP8: hidden at 5 s the opening stays up, and shown again it goes on until Next ends it', (
      tester,
    ) async {
      final rig = await openOpeningNight(tester);
      await startAndSeeOpening(tester);
      await elapseS(tester, 5);

      rig.presence.hidden();
      await tester.pump();
      rig.clock.ms += 20000;
      await elapseS(tester, 20);
      expect(openingScreen, findsOneWidget, reason: '20 s hidden does not run the opening out');
      await rig.presence.shown();
      await tester.pump();

      await elapseS(tester, 30);
      expect(openingScreen, findsOneWidget, reason: 'still showing 30 s after it is shown again: no card ends by time');
      await nextThroughCards(tester);
      expectGameOneOpen(tester);
      expectNightKept(tester);
    });

    testWidgets('OP8: hidden over 30 s abandons nothing and the opening resumes', (tester) async {
      final rig = await openOpeningNight(tester);
      await startAndSeeOpening(tester);
      await elapseS(tester, 5);

      rig.presence.hidden();
      await tester.pump();
      rig.clock.ms += 45000;
      await elapseS(tester, 45);
      await rig.presence.shown();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expectNightKept(tester);
      expect(openingScreen, findsOneWidget, reason: 'the opening is not a round: it resumes');
      expect(rig.fake.gameHost.viewEnds, isEmpty, reason: 'no game was ended');
      await elapseS(tester, 30);
      expect(openingScreen, findsOneWidget, reason: 'still showing 30 s after it is shown again: no card ends by time');
      await nextThroughCards(tester);
      expectGameOneOpen(tester);
    });

    testWidgets('OP9: the vote comes first, then the opening shows "Game 1: <voted game>"', (tester) async {
      await openOpeningNight(tester, settings: voteNight, overrides: [noVotes()]);
      await tapStartPick(tester);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(NightVoteScreen), findsOneWidget, reason: 'the vote comes first');
      expect(openingScreen, findsNothing, reason: 'the opening waits for the vote');

      await elapseS(tester, nightVoteShowResultS + 1);
      expect(await waitForOpening(tester, maxS: 10), isTrue, reason: 'after the vote the opening shows');
      await nextThroughCards(tester, cards: openingLongCards - 1);

      expect(
        find.text('Game 1: ${NightSetupText.bumperRound}'),
        findsOneWidget,
        reason: 'the voted game is named on beat 4',
      );
    });

    testWidgets('OP10: a phone host with only its own player gets the solo opening', (tester) async {
      await openOpeningNight(tester, players: 1, phoneHost: true);
      await tapShapeRace(tester);
      expect(await waitForOpening(tester), isTrue, reason: 'Start the night shows the opening on a phone host');
      expect(find.text('Meet the city'), findsOneWidget, reason: 'beat 1');

      await nextThroughCards(tester, cards: 2);
      expect(find.text('Reach the Plaza in 5 games.'), findsOneWidget, reason: 'solo beat 3');
      await nextThroughCards(tester, cards: 1);
      expect(find.text('Shape Race pays 5'), findsOneWidget, reason: 'solo beat 4');
    });

    testWidgets('OP11: a phone that joins during the opening is not seated then, a dropped phone does not stall it', (
      tester,
    ) async {
      final rig = await openOpeningNight(tester);
      await tapBumper(tester);
      final first = app(tester).read(cityNightProvider)!;
      final seats = first.playerIds;
      final price = first.rules.tileCost;
      final cityAtStart = first.toJson().toString();
      expect(seats, ['p1', 'p2', 'p3', 'p4'], reason: 'the night is frozen at its four players');
      await elapseS(tester, 3);

      rig.fake.state = withController(rig.fake.state, phoneInfo('p5', 5));
      rig.fake.emit();
      await elapseS(tester, 1);
      rig.fake.removeController('p3');
      await elapseS(tester, 2);

      final during = app(tester).read(cityNightProvider)!;
      expect(during.playerIds, seats, reason: 'the late phone is not seated, the dropped one keeps its seat');
      expect(during.rules.tileCost, price, reason: 'the price is unchanged');
      expect(during.toJson().toString(), cityAtStart, reason: 'tags, tokens and Bolts are unchanged');

      await nextThroughCards(tester);
      expectGameOneOpen(tester);
      expect(app(tester).read(cityNightProvider)!.playerIds, [...seats, 'p5'], reason: 'p5 enters at game 1, p3 stays');
    });

    testWidgets('OP12: a rotating picker (game 1 unknown) shows no pay box and no "Game 1" line', (tester) async {
      await openOpeningNight(tester, settings: rotatingNight);
      await tapStartPick(tester);
      expect(await waitForOpening(tester), isTrue, reason: 'Start the night shows the opening');

      for (var card = 1; card <= openingLongCards; card++) {
        expect(find.textContaining('Shape Race pays'), findsNothing, reason: 'no pay box on card $card');
        expect(find.textContaining('Game 1:'), findsNothing, reason: 'no Game 1 banner on card $card');
        if (card < openingLongCards) await nextThroughCards(tester, cards: 1);
      }
    });

    testWidgets('OP13: a null pop with the start card up counts as Skip; the night is kept', (tester) async {
      await openOpeningNight(tester);
      await startAndSeeOpening(tester);
      await elapseS(tester, 5);

      final route = ModalRoute.of(tester.element(openingScreen))!;
      route.navigator!.removeRoute(route);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expectGameOneOpen(tester);
      expectNightKept(tester);
    });

    testWidgets('OP13: a null pop with the start card gone drops the unplayed night', (tester) async {
      await openOpeningNight(tester);
      await startAndSeeOpening(tester);
      await elapseS(tester, 5);

      final start = ModalRoute.of(tester.element(find.byType(NightStartScreen, skipOffstage: false)))!;
      final route = ModalRoute.of(tester.element(openingScreen))!;
      start.navigator!.removeRoute(start);
      await tester.pump();
      route.navigator!.removeRoute(route);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(GameScreen), findsNothing, reason: 'nothing continues without the start card');
      expect(app(tester).read(partyNightProvider), isNull, reason: 'the unplayed night is dropped');
    });
  });
}
