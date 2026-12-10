import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/night_flow.dart';
import 'package:party_host/src/night/night_flow_provider.dart';

import '../support/host_harness.dart';
import 'opening_support.dart';

/// opening1a system cases OP1-OP6 (docs/test/system-test-plan.md): the real start card on a TV host (remote phones only),
/// with City Rush's opening between "Start the night" and game 1. They are written before the opening exists and pass
/// unchanged once it is wired in; the controls (OP5, OP6) pass both before and after. Remote phones are the fake host's
/// controllers, so traffic to them is counted by type on the fake game host.
///
/// OP7 to OP13 are in opening_night_more_test.dart.
void main() {
  group('opening1a: the opening after Start the night', () {
    testWidgets(
      'OP1: the opening shows before game 1, the flow waits in setup, game 1 opens after Next through all cards',
      (tester) async {
        await openOpeningNight(tester);
        await tapBumper(tester);

        expect(await waitForOpening(tester), isTrue, reason: 'Start the night shows the opening (Key openingScreen)');
        expect(find.byKey(openingShortKey), findsNothing, reason: 'a first night on this device is the long version');
        expect(find.byType(GameScreen), findsNothing, reason: 'game 1 is not open yet');
        expect(find.byType(JoinScreen), findsNothing);
        final container = app(tester);
        expect(
          container.read(nightFlowControllerProvider)!.flow.stage,
          NightStage.setup,
          reason: 'the flow has not started',
        );
        expect(container.read(roundPhaseProvider).isOn, isFalse, reason: 'no round is on');
        expect(container.read(partyNightProvider)!.round, 0, reason: 'no round recorded');

        await elapseS(tester, 30);
        expect(openingScreen, findsOneWidget, reason: 'the opening does not end by itself after 30 s');
        await nextThroughCards(tester);
        expectGameOneOpen(tester);
        expectNightKept(tester);
      },
    );

    testWidgets('OP2: Skip on beat 2 closes the opening at once; game 1 opens and the night is saved', (tester) async {
      await openOpeningNight(tester);
      await startAndSeeOpening(tester);
      await elapseS(tester, 5);
      expect(openingScreen, findsOneWidget, reason: 'beat 2 is still showing at about 5 s');

      await tapSkip(tester);

      expectGameOneOpen(tester);
      expectNightKept(tester);
    });

    testWidgets('OP2b: Enter on the focused Skip button skips', (tester) async {
      await openOpeningNight(tester);
      await startAndSeeOpening(tester);
      await elapseS(tester, 5);
      // Next has the focus at first; the D-pad moves it to Skip.
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(
        Focus.of(tester.element(find.byKey(openingSkipKey))).hasFocus,
        isTrue,
        reason: 'the Skip button holds the focus',
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expectGameOneOpen(tester);
      expectNightKept(tester);
    });

    testWidgets('OP3: a system back during the opening acts as Skip; the night is not dropped', (tester) async {
      await openOpeningNight(tester);
      await startAndSeeOpening(tester);
      await elapseS(tester, 5);

      await systemBack(tester);

      expectGameOneOpen(tester);
      expectNightKept(tester);
    });

    testWidgets('OP3: Escape during the opening acts as Skip; the night is not dropped', (tester) async {
      await openOpeningNight(tester);
      await startAndSeeOpening(tester);
      await elapseS(tester, 5);

      await escapeKey(tester);

      expectGameOneOpen(tester);
      expectNightKept(tester);
    });

    testWidgets('OP4: a long version run to its end gives a one-card short one the next night', (tester) async {
      await openOpeningNight(tester);
      await startAndSeeOpening(tester);
      expect(find.byKey(openingShortKey), findsNothing, reason: 'the first night is the long version');
      await nextThroughCards(tester);
      expectGameOneOpen(tester);
      expect(
        app(tester).read(prefsProvider).getBool(openingSeenKey),
        isTrue,
        reason: 'the long version ran to its end',
      );

      await backOutToStartCard(tester);
      await startAndSeeOpening(tester);
      expect(
        find.byKey(openingShortKey),
        findsOneWidget,
        reason: 'the second night on this device is the short version',
      );
      await elapseS(tester, 30);
      expect(openingScreen, findsOneWidget, reason: 'the short version does not end by itself after 30 s');
      await nextThroughCards(tester, cards: openingShortCards);
      expectGameOneOpen(tester);
    });

    testWidgets('OP4: with Show the intro on the long version runs again', (tester) async {
      await openOpeningNight(tester);
      await startAndSeeOpening(tester);
      await nextThroughCards(tester);
      expect(app(tester).read(prefsProvider).getBool(openingSeenKey), isTrue);
      await backOutToStartCard(tester);

      await tapVisible(tester, find.byKey(const Key('nightSetup')));
      await tester.pumpAndSettle();
      expect(find.byKey(showIntroKey), findsOneWidget, reason: 'the setup screen has the Show the intro switch');
      await tapVisible(tester, find.byKey(showIntroKey));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byKey(const Key('setupDone')));
      await tester.pumpAndSettle();

      await startAndSeeOpening(tester);
      expect(find.byKey(openingShortKey), findsNothing, reason: 'Show the intro gives the long version again');
      await elapseS(tester, 10);
      expect(openingScreen, findsOneWidget, reason: 'still up at 10 s, past the short version\'s end');
    });

    testWidgets('OP4: a skipped long version gives the long version again next time', (tester) async {
      await openOpeningNight(tester);
      await startAndSeeOpening(tester);
      await elapseS(tester, 5);
      await tapSkip(tester);
      expectGameOneOpen(tester);
      expect(app(tester).read(prefsProvider).getBool(openingSeenKey), isNot(true), reason: 'a skip is not "seen"');

      await backOutToStartCard(tester);
      await startAndSeeOpening(tester);

      expect(find.byKey(openingShortKey), findsNothing, reason: 'the long version again');
      await elapseS(tester, 10);
      expect(openingScreen, findsOneWidget, reason: 'still up at 10 s');
    });

    testWidgets('OP5 (control): a Quick night has no opening and game 1 opens as today', (tester) async {
      await openOpeningNight(tester, settings: quickNight);
      await tapBumper(tester);
      await elapseS(tester, 1);

      expect(openingScreen, findsNothing, reason: 'a Quick night has no city, so no opening');
      expect(find.byType(GameScreen), findsOneWidget, reason: 'game 1 opens at once');
      expect(app(tester).read(cityNightProvider), isNull, reason: 'no City night in a Quick night');
      expect(app(tester).read(partyNightProvider), isNotNull);
      await elapseS(tester, 21);
      expect(find.byType(GameScreen), findsOneWidget, reason: 'and it stays');
    });

    testWidgets('OP6 (control): the phones hear nothing new during the opening; Bolts and the city are unchanged', (
      tester,
    ) async {
      final rig = await openOpeningNight(tester);
      final before = phoneTraffic(rig.fake);
      await tapBumper(tester);
      final city = app(tester).read(cityNightProvider)!;
      final cityAtStart = city.toJson().toString();

      // The whole window up to the moment the opening ends (19 s), with or without an opening.
      await elapseS(tester, 19);

      expect(phoneTraffic(rig.fake), before, reason: 'no view, frame, result, away, haptic or rating message by type');
      final roster = rig.fake.gameHost.players.map((p) => p.id).toSet();
      expect(
        rig.fake.gameHost.layouts.keys.toSet().difference(roster),
        isEmpty,
        reason: 'only seated phones are addressed',
      );
      expect(
        app(tester).read(cityNightProvider)!.toJson().toString(),
        cityAtStart,
        reason: 'Bolts and the city are unchanged',
      );
      for (final id in city.playerIds) {
        expect(app(tester).read(cityNightProvider)!.bolts(id), 0, reason: 'no Bolts are paid by an opening');
      }
      await nextThroughCards(tester);
      expectGameOneOpen(tester);
    });
  });
}
