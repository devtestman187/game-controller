import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/night_flow.dart';
import 'package:party_host/src/night/night_flow_controller.dart';
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/ui/last_round_beat.dart';
import 'package:party_host/testing.dart';

import 'support/all_looks.dart';
import 'support/night_harness.dart';
import 'support/toy_fonts.dart';

/// A timer that never fires: the tests step the night by hand with next().
final class _NoTimer implements Timer {
  @override
  void cancel() {}

  @override
  bool get isActive => false;

  @override
  int get tick => 0;
}

Timer _noSchedule(Duration after, void Function() fire) => _NoTimer();

/// The games of the nights here: a City Rush night has five, a Quick night three.
const _cityRounds = 5;
const _quickRounds = 3;

/// The three phones of the night, P1 first, and one round's points.
const _ids = ['p1', 'p2', 'p3'];
const _points = {'p1': 9, 'p2': 5, 'p3': 2};

final _cityRush = const NightSettings(length: NightLength.five, cityRush: true);

const _beatKey = Key('lastRoundBeat');
const _backKey = Key('nightBackToGames');

/// The text [text] inside the last round beat (the scoreboard under it has its own banner).
Finder _inBeat(String text) => find.descendant(of: find.byKey(_beatKey), matching: find.text(text));

/// Moves a controller from its start through round [round]'s how-to card (not yet started).
void _toHowTo(NightFlowController flow, int round) {
  if (flow.events.isEmpty) {
    flow
      ..begin()
      ..next();
  }
  while (flow.flow.round < round || flow.flow.stage != NightStage.howTo) {
    if (flow.flow.stage == NightStage.howTo) flow.startNow();
    if (flow.flow.stage == NightStage.round) flow.roundEnded();
    flow.next();
    flow.next();
  }
}

void main() {
  setUpAll(loadLookFonts);

  group('NightFlowController.lastRoundBeat', () {
    NightFlowController night() {
      final flow = NightFlowController(rounds: _quickRounds, schedule: _noSchedule);
      addTearDown(flow.dispose);
      return flow;
    }

    test('it is null before the night begins and at the how-to cards of earlier rounds', () {
      final flow = night();
      expect(flow.lastRoundBeat.value, isNull, reason: 'nothing is emitted yet');
      _toHowTo(flow, 1);
      expect(flow.flow.stage, NightStage.howTo);
      expect(flow.lastRoundBeat.value, isNull, reason: 'round 1 of 3 is not the last');
      _toHowTo(flow, 2);
      expect(flow.flow.round, 2);
      expect(flow.lastRoundBeat.value, isNull, reason: 'round 2 of 3 is not the last');
    });

    test('it holds the round at the last how-to card, and startNow ends it', () {
      final flow = night();
      _toHowTo(flow, _quickRounds);
      expect(flow.lastRoundBeat.value, _quickRounds);
      flow.startNow();
      expect(flow.flow.stage, NightStage.round);
      expect(flow.lastRoundBeat.value, isNull, reason: 'the round started');
    });

    test('it ends when the last round is started by the how-to wait, and stays null at the scoreboard', () {
      final flow = night();
      final hooks = _StartingHooks();
      flow.hooks = hooks;
      _toHowTo(flow, _quickRounds);
      expect(flow.lastRoundBeat.value, _quickRounds);
      flow.next();
      expect(hooks.started, [(_quickRounds, true)]);
      expect(flow.lastRoundBeat.value, isNull, reason: 'NightRoundStarted ends the beat');
      flow.roundEnded();
      flow.next();
      expect(flow.lastRoundBeat.value, isNull, reason: 'the last scoreboard is no how-to card');
    });

    test('a replayed night keeps it null at the scoreboard of the last played round', () {
      final flow = NightFlowController.resumed(rounds: _quickRounds, playedRounds: _quickRounds, schedule: _noSchedule);
      addTearDown(flow.dispose);
      expect(flow.lastRoundBeat.value, isNull);
    });
  });

  for (final look in HostLook.values) {
    group('the last round beat on the scoreboard, $look', () {
      /// A night of [settings] with [played] games recorded, on the scoreboard; the controller waits by hand.
      Future<ProviderContainer> pumpNight(WidgetTester tester, NightSettings settings, int played) async {
        final fake = await pumpHostLook(
          tester,
          look,
          screen: const NightScoreboardScreen(),
          overrides: [nightScheduleProvider.overrideWithValue(_noSchedule)],
        );
        fake.removeController('p1');
        fake.removeController('p2');
        var state = fake.state;
        for (var i = 0; i < _ids.length; i++) {
          state = withController(state, phoneInfo(_ids[i], i + 1));
        }
        fake.state = state;
        fake.emit();
        await tester.pumpAndSettle();
        final container = appContainer(tester);
        container.read(nightSettingsProvider.notifier).update(settings);
        final night = container.read(partyNightProvider.notifier)..start(length: settings.length, awards: threeAwards);
        for (var i = 0; i < played; i++) {
          night.recordRound(roundResult(points: _points, winners: {'p1'}));
        }
        await tester.pumpAndSettle();
        return container;
      }

      /// Runs the night's stop and the how-to card after the scoreboard by hand.
      void toNextHowTo(ProviderContainer container) {
        container.read(nightFlowControllerProvider)!
          ..stopHook = null
          ..next();
      }

      testWidgets('at the City night\'s last how-to card the beat shows its words and the x2 chip', (tester) async {
        final container = await pumpNight(tester, _cityRush, _cityRounds - 1);
        expect(find.byKey(_beatKey), findsNothing, reason: 'the scoreboard of game 4 shows no beat');
        toNextHowTo(container);
        await tester.pumpAndSettle();
        expect(find.byKey(_beatKey), findsOneWidget);
        // The scoreboard under the beat has its own banner, so the words are looked for inside the beat only.
        expect(_inBeat(NightText.lastGameBanner), findsOneWidget, reason: 'the City Rush words');
        expect(_inBeat(NightText.lastRoundBanner), findsNothing, reason: 'not the party words');
        expect(_inBeat(NightText.lastRoundChip), findsOneWidget);
        expect(_inBeat(NightText.gameOf(_cityRounds, _cityRounds)), findsOneWidget, reason: 'the game count');
        expect(_inBeat(NightText.roundOf(_cityRounds, _cityRounds)), findsNothing, reason: 'not the round count');
        expect(tester.getSize(find.byKey(_beatKey)), tester.getSize(find.byType(NightScoreboardScreen)));
      });

      testWidgets('a party night\'s beat (not City Rush) shows the party words and the round count', (tester) async {
        await pumpHostLook(tester, look, screen: const LastRoundBeat(rounds: _quickRounds));
        await tester.pumpAndSettle();
        expect(find.byKey(_beatKey), findsOneWidget);
        expect(_inBeat(NightText.lastRoundBanner), findsOneWidget, reason: 'the party words');
        expect(_inBeat(NightText.lastGameBanner), findsNothing, reason: 'not the City Rush words');
        expect(_inBeat(NightText.lastRoundChip), findsOneWidget);
        expect(_inBeat(NightText.roundOf(_quickRounds, _quickRounds)), findsOneWidget, reason: 'the round count');
        expect(_inBeat(NightText.gameOf(_quickRounds, _quickRounds)), findsNothing, reason: 'not the game count');
      });

      testWidgets('at game 3\'s how-to card of a City night there is no beat', (tester) async {
        final container = await pumpNight(tester, _cityRush, 2);
        toNextHowTo(container);
        await tester.pumpAndSettle();
        expect(container.read(nightFlowControllerProvider)!.flow.round, 3);
        expect(find.byKey(_beatKey), findsNothing);
      });

      testWidgets('a Quick night shows no beat at its last how-to card', (tester) async {
        final container = await pumpNight(tester, const NightSettings(), _quickRounds - 1);
        toNextHowTo(container);
        await tester.pumpAndSettle();
        final flow = container.read(nightFlowControllerProvider)!;
        expect(flow.lastRoundBeat.value, _quickRounds, reason: 'the controller is at the last how-to card');
        expect(find.byKey(_beatKey), findsNothing);
      });

      testWidgets('taps on the buttons under the beat do nothing, and the beat ends with startNow', (tester) async {
        final container = await pumpNight(tester, _cityRush, _cityRounds - 1);
        toNextHowTo(container);
        await tester.pumpAndSettle();
        // The map home has no footer band (it is full-bleed); its way-on buttons stand over the map's lower right (the TV
        // look's HostButtons) or are tiles of the host phone's rail (its Start game or game buttons).
        final button = look == HostLook.menu
            ? find
                  .byWidgetPredicate(
                    (w) => w.key == const Key('mapHomeStartGame') || w.key == const Key('nightShapeRace'),
                  )
                  .first
            : find.descendant(of: find.byKey(const Key('nightMapHome')), matching: find.byType(HostButton)).first;
        expect(button.hitTestable(), findsNothing, reason: 'the beat is on top of the footer button');
        await tester.tap(button, warnIfMissed: false);
        await tester.pump();
        expect(find.byKey(_beatKey), findsOneWidget, reason: 'a tap on the beat does not leave it');
        expect(find.byType(NightScoreboardScreen), findsOneWidget, reason: 'no round screen opened');
        container.read(nightFlowControllerProvider)!.startNow();
        await tester.pumpAndSettle();
        expect(find.byKey(_beatKey), findsNothing);
      });

      testWidgets('a City night over with its last stop pending has no Back to games, and has it once final', (
        tester,
      ) async {
        final container = await pumpNight(tester, _cityRush, _cityRounds);
        expect(find.byKey(_backKey), findsNothing, reason: 'Back to games would skip the last stop');
        container.read(cityNightProvider.notifier).commitStop(_cityRounds);
        await tester.pumpAndSettle();
        expect(find.byKey(_backKey), findsOneWidget);
      });
    });
  }
}

class _StartingHooks implements NightRoundHooks {
  final List<(int, bool)> started = [];

  @override
  bool startRound(int round, bool lastRound) {
    started.add((round, lastRound));
    return true;
  }

  @override
  void replaceRound(int round, {required bool sameGame}) {}
}
