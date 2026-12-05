import 'dart:math';

import 'package:connection/connection.dart' show GamePlayer, GamepadButton;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/night_pick_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/night/variant.dart';
import 'package:party_host/testing.dart';
import 'package:puzzle_game/puzzle_game.dart';

import '../support/fake_prefs.dart';
import '../support/host_harness.dart';
import '../support/night_harness.dart';
import 'opening_support.dart';

/// Support for the seating58 system cases (SE1-SE14, docs/test/system-test-plan.md). They drive only what a host shows
/// and does today: the real start card, the hand pick, the join screen, the puzzle round and the night's picker, with
/// the fake host's phones (no WebSocket).

/// The Bolts a team round pays the winners and the losers in game 1 of a City Rush night (the rules' team pay).
const teamWinnerBolts = 3;
const teamLoserBolts = 1;

/// A City Rush night that may play only Easy games (Hardest = Easy, as a Kids night has it).
const easyOnlyNight = NightSettings(
  length: NightLength.five,
  cityRush: true,
  picker: NightPicker.host,
  difficultyMax: Level.easy,
);

/// The players the fake host lists, in join order.
List<GamePlayer> rosterOf(OpeningRig rig) => rig.fake.gameHost.players;

/// A night's start card with [players] phones, its Shape Race button tapped (the opening, when the night has one, is
/// skipped) and the hand pick of the puzzle's level open.
Future<OpeningRig> openHandPick(
  WidgetTester tester, {
  required int players,
  NightSettings settings = cityRushNight,
  int? maxPerSide,
}) async {
  // The start card's player rows overflow the 392 px body by 50 px at 7 and 8 players (found by SE3 and SE4, reported:
  // night_start_screen.dart's start column), so those cards are drawn on a taller window and the stage goes back to
  // 960x540 for the hand pick and the join screen, the sizes the seats are judged at.
  final rig = await openOpeningNight(
    tester,
    players: players,
    settings: settings,
    size: players > 6 ? const Size(960, 720) : const Size(960, 540),
  );
  if (maxPerSide != null) {
    app(tester).read(puzzleSettingsProvider.notifier).set(PuzzleSettings.defaults.withValue('maxPerSide', maxPerSide));
  }
  await tapShapeRace(tester);
  if (await waitForOpening(tester, maxS: 1)) await tapSkip(tester);
  tester.view.physicalSize = const Size(960, 540);
  await tester.pumpAndSettle();
  expect(find.byType(ShapeRaceScreen), findsOneWidget, reason: 'game 1 opens on Shape Race\'s hand pick');
  return rig;
}

/// The hand pick's "any puzzle" button of [level].
Finder levelButton(Level level) => find.byKey(Key('random-${level.name}'));

/// Picks [level] on the hand pick: the join screen opens.
Future<void> pickLevel(WidgetTester tester, Level level) async {
  await tapVisible(tester, levelButton(level));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  expect(find.byType(JoinScreen), findsOneWidget, reason: '${level.name} opens the join screen');
}

/// The hand pick, then the join screen of [level], then every phone presses A.
Future<OpeningRig> joinedNight(
  WidgetTester tester, {
  required int players,
  required Level level,
  NightSettings settings = cityRushNight,
  int? maxPerSide,
}) async {
  final rig = await openHandPick(tester, players: players, settings: settings, maxPerSide: maxPerSide);
  await pickLevel(tester, level);
  for (final p in rosterOf(rig)) {
    await press(tester, rig.fake, p.id, GamepadButton.a);
  }
  return rig;
}

/// How many of the roster's players the join screen shows on [side] ('left' or 'right').
int seatedOn(WidgetTester tester, OpeningRig rig, String side) {
  final panel = find.byKey(Key('side-$side'));
  return rosterOf(rig)
      .where((p) => find.descendant(of: panel, matching: find.text(p.label)).evaluate().isNotEmpty)
      .length;
}

/// The join screen seats [left] and [right] players and nobody is left watching.
void expectEverySeated(WidgetTester tester, OpeningRig rig, {required int left, required int right}) {
  expect(find.byKey(const Key('notJoined')), findsNothing, reason: 'no "Game full, watching" line: nobody waits');
  expect(find.textContaining('Game full, watching'), findsNothing);
  expect(seatedOn(tester, rig, 'left'), left, reason: 'players on the left side');
  expect(seatedOn(tester, rig, 'right'), right, reason: 'players on the right side');
}

/// The first player starts the match and the left side finishes its board first: the round plays to its end through
/// PuzzleScreen, and Next records it. The City night pays the left side [teamWinnerBolts] and the right side
/// [teamLoserBolts]. [left] and [right] are the sides' sizes.
Future<void> playRealRound(WidgetTester tester, OpeningRig rig, {required int left, required int right}) async {
  final ids = [for (final p in rosterOf(rig)) p.id];
  final city = app(tester).read(cityNightProvider)!;
  final before = {for (final id in ids) id: city.bolts(id)};
  await press(tester, rig.fake, ids.first, GamepadButton.start);
  await navigated(tester);
  expect(find.byType(PuzzleScreen), findsOneWidget, reason: 'Start opens the round');
  final match = tester.state<PuzzlePlayViewState>(find.byType(PuzzlePlayView)).match;
  expect(match.teams.length, ids.length, reason: 'every phone plays');
  expect(match.teams.values.where((s) => s == PuzzleSide.left).length, left);
  expect(match.teams.values.where((s) => s == PuzzleSide.right).length, right);
  lockEveryPiece(tester);
  await endRound(tester);
  expect(find.byKey(const Key('next')), findsOneWidget, reason: 'the round ended and a night goes on with Next');
  await tester.tap(find.byKey(const Key('next')));
  await navigated(tester);
  expect(app(tester).read(partyNightProvider)!.round, 1, reason: 'the round is in the night');
  for (final id in ids) {
    final won = match.teams[id] == PuzzleSide.left;
    expect(
      city.bolts(id) - before[id]!,
      won ? teamWinnerBolts : teamLoserBolts,
      reason: '$id ${won ? 'won' : 'lost'} the team round',
    );
  }
}

/// The night's first [rounds] picks of the real [NightPickNotifier] on a City Rush night of [players] players, with
/// the [pickerKind] (the shuffle by default) and [seed]; null where the picker names no game. The roster is [players] players of the
/// night's start. Run it inside `tester.runAsync`: the map library loads on the real clock.
Future<List<Variant?>> shufflePicks({
  required int players,
  required NightSettings settings,
  required int seed,
  int rounds = 5,
  NightPicker pickerKind = NightPicker.shuffle,
}) async {
  final container = ProviderContainer(
    overrides: [
      prefsProvider.overrideWithValue(FakePrefs()),
      gamePlayersProvider.overrideWith(TestRoster.new),
      arenaMapLibraryProvider.overrideWith((ref) => testMaps()),
      nightRandomProvider.overrideWithValue(Random(seed)),
    ],
  );
  try {
    await container.read(arenaMapLibraryProvider.future);
    (container.read(gamePlayersProvider.notifier) as TestRoster).put([
      for (var n = 1; n <= players; n++) nightPlayer('p$n', n),
    ]);
    container.read(nightSettingsProvider.notifier).update(settings.copyWith(picker: pickerKind));
    container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
    final picker = container.read(nightPickProvider.notifier);
    return [for (var round = 1; round <= rounds; round++) picker.pickFor(round)?.variant];
  } finally {
    container.dispose();
  }
}

/// Phone number [n] joins the fake host now, holding nothing (a phone that arrives after the night has started).
Future<void> phoneJoins(WidgetTester tester, OpeningRig rig, int n) async {
  rig.fake.state = withController(rig.fake.state, phoneInfo('p$n', n));
  rig.fake.emit();
  await neutral(tester, rig.fake, ['p$n']);
}

/// The match on the screen now (the puzzle round's).
PuzzleMatch currentMatch(WidgetTester tester) => tester.state<PuzzlePlayViewState>(find.byType(PuzzlePlayView)).match;

/// [starter] starts the match; the left board finishes (and, with [draw], the right one in the same step); Next records
/// the round. Returns the match and the Bolts each of the City night's players was paid for it.
Future<({PuzzleMatch match, Map<String, int> paid})> playToNext(
  WidgetTester tester,
  OpeningRig rig, {
  String starter = 'p1',
  bool draw = false,
}) async {
  final city = app(tester).read(cityNightProvider)!;
  final before = {for (final id in city.playerIds) id: city.bolts(id)};
  await press(tester, rig.fake, starter, GamepadButton.start);
  await navigated(tester);
  expect(find.byType(PuzzleScreen), findsOneWidget, reason: 'Start opens the round');
  final match = currentMatch(tester);
  lockEveryPiece(tester);
  if (draw) lockEveryPiece(tester, side: PuzzleSide.right);
  await endRound(tester);
  expect(find.byKey(const Key('next')), findsOneWidget, reason: 'the round ended and a night goes on with Next');
  await tester.tap(find.byKey(const Key('next')));
  await navigated(tester);
  return (match: match, paid: {for (final id in city.playerIds) id: city.bolts(id) - before[id]!});
}

/// The seeds the picker cases draw with: a night of five rounds each.
final pickSeeds = [for (var seed = 1; seed <= 12; seed++) seed];
