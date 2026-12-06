import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/night/night_vote.dart';
import 'package:party_host/src/ui/night_vote_screen.dart';
import 'package:party_host/testing.dart';
import 'package:protocol/protocol.dart';
import 'package:puzzle_game/puzzle_game.dart';

import '../support/host_harness.dart';
import '../support/night_harness.dart';

/// A host that goes away for over 30 s inside a City Rush party night (hostaway1, solo playtest S4 and S11): the
/// night and the City night must survive, between games and during one. The widget harness is used and not the City
/// rig, because the rig has no HostService and plays rounds without game screens.
///
/// The phone host's own wiring is rebuilt here: a [HostPresence] on an injected clock whose onAbandon calls
/// [abandonRound] on a context inside the app's navigator (controller_app phone_host.dart does the same).

/// The text the host sees when a game in the night ended because they were away.
const _awayLine = 'The game ended because you were away too long.';

const _cityRush = NightSettings(length: NightLength.five, cityRush: true, picker: NightPicker.host);

/// The hidden time in ms: well over the 30 s grace.
const _awayMs = 60000;

/// What one test holds: the app, its fake host and the presence wired to it.
final class _Rig {
  _Rig(this.fake, this.presence, this.clock);

  final FakeHostService fake;
  final HostPresence presence;
  final _Clock clock;
}

final class _Clock {
  int ms = 0;
}

/// A City Rush night's start card with one player (p1), or two with [players], and the presence wired in as the phone
/// host wires it. The app's away signal is the presence's.
Future<_Rig> _openNightApp(
  WidgetTester tester, {
  int players = 1,
  NightSettings settings = _cityRush,
  List<Override> overrides = const [],
}) async {
  final awayProxy = ValueNotifier<bool>(false);
  addTearDown(awayProxy.dispose);
  final fake = await pumpHost(
    tester,
    screen: const StubHome(),
    overrides: [hostAwayProvider.overrideWithValue(awayProxy), ...overrides],
  );
  if (players > 1) {
    fake.state = withController(fake.state, phoneInfo('p2', 2));
    fake.emit();
  }
  await neutral(tester, fake, [for (var i = 1; i <= players; i++) 'p$i']);
  final clock = _Clock();
  late final HostPresence presence;
  presence = HostPresence(
    host: fake,
    nowMs: () => clock.ms,
    onAbandon: () {
      // The shell's context: inside the app's navigator, as the phone host's navigator key gives it.
      return abandonRound(tester.element(find.byType(StubHome, skipOffstage: false)));
    },
  );
  addTearDown(presence.dispose);
  presence.away.addListener(() => awayProxy.value = presence.away.value);
  appContainer(tester).read(nightSettingsProvider.notifier).update(settings);
  await openNight(tester);
  return _Rig(fake, presence, clock);
}

/// Hides the app, leaves it hidden for [ms], and brings it back; then lets the screens settle.
Future<void> _hostAway(WidgetTester tester, _Rig rig, {int ms = _awayMs}) async {
  rig.presence.hidden();
  await tester.pump();
  rig.clock.ms += ms;
  await rig.presence.shown();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

/// The vote as picker over the Bumper Round's maps only, with City Rush on, so the voted game is the Arena.
const _voteNight = NightSettings(
  length: NightLength.five,
  cityRush: true,
  picker: NightPicker.vote,
  pool: {'bumperRound'},
);

/// A vote starter that records the round each vote was run for and hands out no round: nobody votes, so the vote
/// settles by chance on a pool of one game.
Override _countingVotes(List<int> rounds) => voteStarterProvider.overrideWithValue((setup, duration) {
  rounds.add(setup.round);
  return null;
});

/// Lets the time run in whole seconds until [key] is on screen. Between games the way on (Start game N, or the two game
/// buttons) shows only at the how-to card, once the stop has ended (map-home B5), so the stop is waited out first; the
/// start card's buttons are there at once. The how-to card's own wait is 6 s, so a second's step finds the button early.
Future<void> _untilShown(WidgetTester tester, Key key) async {
  for (var waited = 0; waited < 180 && find.byKey(key).evaluate().isEmpty; waited++) {
    await tester.pump(const Duration(seconds: 1));
  }
  expect(find.byKey(key), findsOneWidget, reason: 'the button for the next game is on screen');
}

/// Taps [key] (the start card's vote start or the map home's Start game), lets the vote settle, readies the phones and
/// runs the game in.
Future<void> _startVoted(WidgetTester tester, _Rig rig, Key key) async {
  await _untilShown(tester, key);
  if (find.byKey(const Key('lastRoundBeat')).evaluate().isNotEmpty) {
    // The last round's beat covers the frame and absorbs taps while the night picks: the card's own wait starts it.
    await tester.pump(const Duration(seconds: 7));
  } else if (key == const Key('mapHomeStartGame')) {
    // No settling first: the how-to card's wait bar animates for 6 s, and the game would start by itself meanwhile.
    await tester.tap(find.byKey(key));
  } else {
    await tapVisible(tester, find.byKey(key));
  }
  await tester.pump();
  await tester.pump(const Duration(seconds: nightVoteShowResultS + 1));
  await tester.pump(const Duration(milliseconds: 500));
  await _skipOpening(tester);
  await tester.pumpAndSettle();
  await readyUp(tester, rig.fake);
  await roundStarted(tester);
}

/// A City Rush night shows its opening before game 1 (opening1a): Skip it, so these cases start at game 1 as before.
Future<void> _skipOpening(WidgetTester tester) async {
  final skip = find.byKey(const Key('openingSkip'));
  if (skip.evaluate().isEmpty) return;
  await tester.tap(skip);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

/// The start card's Bumper Round and its waiting card, ready and under way.
Future<void> _startBumper(WidgetTester tester, _Rig rig) async {
  await _untilShown(tester, const Key('nightBumper'));
  // The last round's beat covers the buttons for the how-to card's wait (6 s), then lifts.
  if (find.byKey(const Key('lastRoundBeat')).evaluate().isNotEmpty) await tester.pump(const Duration(seconds: 7));
  await tapVisible(tester, find.byKey(const Key('nightBumper')));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await _skipOpening(tester);
  await readyUp(tester, rig.fake);
  await roundStarted(tester);
}

/// Plays the Arena round out to its results card.
Future<void> _playArenaOut(WidgetTester tester) async {
  while (arenaSnapshot(tester).timeLeftMs! > 0) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

/// Start card -> Bumper Round -> results card.
Future<void> _arenaResults(WidgetTester tester, _Rig rig) async {
  await _startBumper(tester, rig);
  await _playArenaOut(tester);
  expect(find.byKey(const Key('next')), findsOneWidget, reason: 'the round is on its results card');
}

/// Results card Next -> the night's scoreboard.
Future<void> _next(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('next')));
  await navigated(tester);
}

/// Shape Race as the night's round, through the start card, the puzzle pick and the join screen with two players: the
/// race runs when it returns.
Future<void> _startShapeRace(WidgetTester tester, _Rig rig) async {
  await tapVisible(tester, find.byKey(const Key('nightShapeRace')));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await _skipOpening(tester);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('puzzle-house')));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await startRace(tester, rig.fake);
}

/// Shape Race's results card, reached from the race that runs.
Future<void> _shapeRaceResults(WidgetTester tester) async {
  lockEveryPiece(tester);
  await endRound(tester);
  expect(find.byKey(const Key('next')), findsOneWidget, reason: 'the race is on its results card');
}

ProviderContainer _app(WidgetTester tester) => appContainer(tester);

/// The checks every case ends with, in the order the plan names the failures: the night, the City night, the screen.
void _expectNightKept(WidgetTester tester, {required int round}) {
  final night = _app(tester).read(partyNightProvider);
  expect(night, isNotNull, reason: 'the night is kept, not dropped');
  expect(night!.round, round, reason: 'the night\'s round is unchanged');
  expect(_app(tester).read(cityNightProvider), isNotNull, reason: 'the City night is kept, not cleared');
}

void main() {
  group('a host away over 30 s in a party night', () {
    testWidgets('H1: on game 1\'s results card the night, the card and the phones are left alone', (tester) async {
      final rig = await _openNightApp(tester);
      await _arenaResults(tester, rig);

      await _hostAway(tester, rig);

      _expectNightKept(tester, round: 0);
      expect(find.byKey(const Key('next')), findsOneWidget, reason: 'the host is back on the results card');
      expect(find.byType(GamesScreen), findsNothing, reason: 'not the game picker');
      expect(rig.fake.gameHost.hostAways, [30, null], reason: 'the phones hear that the host is back');
      expect(rig.fake.gameHost.viewEnds, isEmpty, reason: 'no view_end over the results card');

      await _next(tester);
      expect(find.byType(NightScoreboardScreen), findsOneWidget, reason: 'Next goes on to the scoreboard');
      expect(_app(tester).read(partyNightProvider)!.round, 1);
    });

    testWidgets('H1b: on a Shape Race results card the night, the card and the phones are left alone', (tester) async {
      final rig = await _openNightApp(tester, players: 2);
      await _startShapeRace(tester, rig);
      await _shapeRaceResults(tester);

      await _hostAway(tester, rig);

      _expectNightKept(tester, round: 0);
      expect(find.byKey(const Key('next')), findsOneWidget, reason: 'the host is back on the results card');
      expect(find.byType(GamesScreen), findsNothing, reason: 'not the game picker');
      expect(rig.fake.gameHost.hostAways, [30, null]);
      expect(rig.fake.gameHost.viewEnds, isEmpty, reason: 'no view_end over the results card');

      await _next(tester);
      expect(find.byType(NightScoreboardScreen), findsOneWidget);
      expect(_app(tester).read(partyNightProvider)!.round, 1);
    });

    testWidgets('H2: in game 2 the game ends abandoned, back on the scoreboard, and the night plays on', (
      tester,
    ) async {
      final rig = await _openNightApp(tester);
      await _arenaResults(tester, rig);
      await _next(tester);
      expect(find.byType(NightScoreboardScreen), findsOneWidget);
      await _startBumper(tester, rig);
      expect(find.byKey(const Key('arena')), findsOneWidget, reason: 'game 2 is playing');

      await _hostAway(tester, rig);

      expect(rig.fake.gameHost.viewEnds.last.reason, ViewEndReason.abandoned, reason: 'the game ends with no winner');
      _expectNightKept(tester, round: 1);
      expect(find.byType(GamesScreen), findsNothing, reason: 'not the game picker');
      expect(find.byType(NightScoreboardScreen), findsOneWidget, reason: 'back on the night\'s scoreboard');
      expect(find.text(_awayLine), findsOneWidget, reason: 'the host is told why');
      expect(rig.fake.gameHost.hostAways, [30, null]);

      // Start replays the slot, and the night plays its five counted games.
      for (var played = 1; played < 5; played++) {
        await _startBumper(tester, rig);
        await _playArenaOut(tester);
        await _next(tester);
        expect(_app(tester).read(partyNightProvider)!.round, played + 1, reason: 'game ${played + 1} counted');
      }
      expect(_app(tester).read(partyNightProvider)!.isOver, isTrue, reason: 'the night crowns after 5 counted games');
    });

    testWidgets('H2v: with the vote as picker the replayed slot votes once and the night crowns', (tester) async {
      final votes = <int>[];
      final rig = await _openNightApp(tester, settings: _voteNight, overrides: [_countingVotes(votes)]);
      await _startVoted(tester, rig, const Key('nightStartPick'));
      await _playArenaOut(tester);
      await _next(tester);
      expect(find.byType(NightScoreboardScreen), findsOneWidget);
      expect(votes, [1, 2], reason: 'one vote for round 1 and one for round 2');
      await _startVoted(tester, rig, const Key('mapHomeStartGame'));
      expect(find.byKey(const Key('arena')), findsOneWidget, reason: 'game 2 is playing');

      await _hostAway(tester, rig);

      expect(rig.fake.gameHost.viewEnds.last.reason, ViewEndReason.abandoned);
      _expectNightKept(tester, round: 1);
      expect(find.byType(NightScoreboardScreen), findsOneWidget, reason: 'back on the scoreboard');
      expect(find.text(_awayLine), findsOneWidget);
      expect(votes, [1, 2], reason: 'the replayed slot keeps its vote: no second vote is run');

      // The replayed game is abandoned too: the slot still has its one vote.
      await _startVoted(tester, rig, const Key('mapHomeStartGame'));
      expect(find.byKey(const Key('arena')), findsOneWidget, reason: 'the slot is replayed');
      await _hostAway(tester, rig);
      expect(find.byType(NightScoreboardScreen), findsOneWidget);
      _expectNightKept(tester, round: 1);
      expect(find.text(_awayLine), findsOneWidget);
      expect(votes, [1, 2], reason: 'one vote per slot, however often the slot is replayed');

      for (var played = 1; played < 5; played++) {
        await _startVoted(tester, rig, const Key('mapHomeStartGame'));
        await _playArenaOut(tester);
        await _next(tester);
        expect(_app(tester).read(partyNightProvider)!.round, played + 1, reason: 'game ${played + 1} counted');
      }
      expect(votes, [1, 2, 3, 4, 5], reason: 'each later slot voted once, and the finished night votes no more');
      expect(_app(tester).read(partyNightProvider)!.isOver, isTrue, reason: 'the night crowns after 5 counted games');
    });

    testWidgets('H3: in game 1 the start card is back with the night kept, and Start plays game 1 again', (
      tester,
    ) async {
      final rig = await _openNightApp(tester);
      await _startBumper(tester, rig);
      expect(find.byKey(const Key('arena')), findsOneWidget, reason: 'game 1 is playing');

      await _hostAway(tester, rig);

      _expectNightKept(tester, round: 0);
      expect(find.byType(GamesScreen), findsNothing, reason: 'not the game picker');
      expect(find.byType(NightStartScreen), findsOneWidget, reason: 'back on the night\'s start card');
      expect(find.text(_awayLine), findsOneWidget, reason: 'the host is told why');
      expect(rig.fake.gameHost.viewEnds.last.reason, ViewEndReason.abandoned);

      await _startBumper(tester, rig);
      await _playArenaOut(tester);
      await _next(tester);
      expect(find.byType(NightScoreboardScreen), findsOneWidget);
      expect(_app(tester).read(partyNightProvider)!.round, 1, reason: 'the replayed game 1 counted');
      expect(_app(tester).read(cityNightProvider)!.gamesPlayed, 1);
    });

    testWidgets('H3b: in a Shape Race game 1 the start card is back with the night kept', (tester) async {
      final rig = await _openNightApp(tester, players: 2);
      await _startShapeRace(tester, rig);
      expect(find.byType(PuzzlePlayView), findsOneWidget, reason: 'game 1 is playing');

      await _hostAway(tester, rig);

      _expectNightKept(tester, round: 0);
      expect(find.byType(GamesScreen), findsNothing, reason: 'not the game picker');
      expect(find.byType(NightStartScreen), findsOneWidget, reason: 'back on the night\'s start card');
      expect(find.text(_awayLine), findsOneWidget, reason: 'the host is told why');
      expect(rig.fake.gameHost.viewEnds.last.reason, ViewEndReason.abandoned);

      await _startShapeRace(tester, rig);
      await _shapeRaceResults(tester);
      await _next(tester);
      expect(find.byType(NightScoreboardScreen), findsOneWidget);
      expect(_app(tester).read(partyNightProvider)!.round, 1, reason: 'the replayed game 1 counted');
      expect(_app(tester).read(cityNightProvider)!.gamesPlayed, 1);
    });

    testWidgets('R1: hidden 20 s in a night resumes the round', (tester) async {
      final rig = await _openNightApp(tester);
      await _startBumper(tester, rig);

      await _hostAway(tester, rig, ms: 20000);

      _expectNightKept(tester, round: 0);
      expect(find.byKey(const Key('arena')), findsOneWidget, reason: 'the round is still on');
      expect(rig.fake.gameHost.hostAways, [30, null]);
      expect(rig.fake.gameHost.viewEnds, isEmpty);
    });
  });
}
