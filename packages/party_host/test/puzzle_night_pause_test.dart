import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/night_flow_controller.dart';
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:party_host/src/night/puzzle_night_pause.dart';
import 'package:puzzle_game/puzzle_game.dart';

import 'support/host_harness.dart';

const _teams = {'p1': PuzzleSide.left, 'p2': PuzzleSide.right};

/// One frame of the round: a session never plays more than GameSession.maxCatchUpS (0.1 s) of one frame.
const _step = Duration(milliseconds: 100);

/// Frames played after a resume: the board time drops by exactly these frames, never by the paused ones too.
const _resumedFrames = 3;

/// The host's puzzle settings with the present on: the screen hands them to the round, whatever the match held.
final class _PresentSettings extends PuzzleSettingsNotifier {
  @override
  PuzzleSettings build() => const PuzzleSettings(chaos: Chaos.party);
}

/// A night in its round stage: the pause menu of the night works on it.
NightFlowController _nightInRound() {
  final controller = NightFlowController(rounds: 2)
    ..begin()
    ..startNow();
  addTearDown(controller.dispose);
  return controller;
}

/// Opens a two-board round with the present switched on, inside the night of [controller].
Future<PuzzleMatch> _openRound(WidgetTester tester, NightFlowController controller) async {
  final match = PuzzleMatch(
    housePuzzle(),
    teams: _teams,
    settings: const PuzzleSettings(chaos: Chaos.party),
    random: Random(1),
  );
  await pumpHost(
    tester,
    screen: const StubHome(),
    overrides: [
      nightFlowControllerProvider.overrideWithValue(controller),
      puzzleSettingsProvider.overrideWith(_PresentSettings.new),
    ],
  );
  tester
      .state<NavigatorState>(find.byType(Navigator))
      .push(
        MaterialPageRoute<void>(
          builder: (_) => PuzzleScreen(
            choice: const PuzzleChoice(level: Level.easy),
            teams: _teams,
            match: match,
          ),
        ),
      );
  await tester.pump();
  await tester.pump(_step);
  return match;
}

/// Plays on until the first present is out: its clock starts at [FuseParams.startDelayS].
Future<void> _untilPresent(WidgetTester tester, PuzzleMatch match) async {
  final steps = (FuseParams.startDelayS * Duration.millisecondsPerSecond / _step.inMilliseconds).ceil() * 2;
  for (var i = 0; i < steps && match.present == null; i++) {
    await tester.pump(_step);
  }
  expect(match.present, isNotNull, reason: 'the present comes once the round passed FuseParams.startDelayS');
}

Future<void> _pumpSteps(WidgetTester tester, int count) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(_step);
  }
}

double _timeLeftS(PuzzleMatch match) => match.sides.first.game.timeLeftS;

void main() {
  testWidgets('the night pausing stands the board time and the present fuse still', (tester) async {
    final controller = _nightInRound();
    final match = await _openRound(tester, controller);
    await _untilPresent(tester, match);
    expect(controller.pause(), isTrue);
    await tester.pump();
    final timeLeftS = _timeLeftS(match);
    final fuseMs = match.present!.fuseMs;
    expect(fuseMs, lessThanOrEqualTo(FuseParams.startFuseMs));
    await _pumpSteps(tester, 6);
    expect(_timeLeftS(match), timeLeftS, reason: 'the board time does not move while the night is paused');
    expect(match.present!.fuseMs, fuseMs, reason: 'the present fuse does not move while the night is paused');
  });

  testWidgets('the night resuming restarts the board time and the fuse from where they stood', (tester) async {
    final controller = _nightInRound();
    final match = await _openRound(tester, controller);
    await _untilPresent(tester, match);
    controller.pause();
    await _pumpSteps(tester, 3);
    final timeLeftS = _timeLeftS(match);
    final fuseMs = match.present!.fuseMs;
    expect(controller.resume(), isTrue);
    await tester.pump();
    await _pumpSteps(tester, _resumedFrames);
    expect(
      _timeLeftS(match),
      closeTo(timeLeftS - _resumedFrames * _step.inMilliseconds / Duration.millisecondsPerSecond, 1e-9),
      reason: 'the board time runs again after the resume, by the frames played and not the paused ones',
    );
    expect(_timeLeftS(match), greaterThan(0), reason: 'it carried on from where it stood, not from the start');
    expect(match.present!.fuseMs, lessThan(fuseMs), reason: 'the present fuse runs again after the resume');
  });

  testWidgets('a round started while the night is paused starts paused', (tester) async {
    final controller = _nightInRound();
    expect(controller.pause(), isTrue);
    final match = await _openRound(tester, controller);
    final timeLeftS = _timeLeftS(match);
    await _pumpSteps(tester, 6);
    expect(_timeLeftS(match), timeLeftS, reason: 'the round never ran: the night was paused first');
    controller.resume();
    await tester.pump();
    await _pumpSteps(tester, 3);
    expect(_timeLeftS(match), lessThan(timeLeftS), reason: 'the resume starts the round');
  });

  test('detach takes the pause out of the night: a later pause does not reach it', () {
    final controller = _nightInRound();
    final pause = PuzzleNightPause(controller);
    pause.detach();
    expect(controller.pause(), isTrue);
    expect(pause.isPaused, isFalse, reason: 'a detached pause is not paused by the night');
  });
}
