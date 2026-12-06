import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/night_final.dart';
import 'package:party_host/src/night/night_flow.dart';
import 'package:party_host/src/night/night_flow_controller.dart';
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:party_host/src/night/night_pick_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/night/night_vote.dart';

import '../support/night_harness.dart';
import 'city_rig.dart';
import 'maphome_tv_support.dart';
import 'systest_support.dart';

// The widget keys of the map home screen (Part B). Slices B3 to B8 must use these names (the full list, with what each
// one is, is at the top of maphome_tv_test.dart). Used here:
//   nightMapHome          the map home screen
//   mapHomeStartGame      the "Start game N" button (a HostButton, label "Start game N")
//   mapHomeWaitBar        the filling part of the wait bar: no width at the how-to card's start, full after pacing.howTo
//   mapHomeVoteStrip      the vote strip, one fixed height whatever the vote is doing
//   mapHomeNextCard       the host phone's next-game card ("Next: <game>, <why>")
// Reused: mapShopRail, railBolts, nightShapeRace, nightBumper, nightScoreboard, nightRow-<id>, nightRoundPoints-<id>,
// nightNextText, nightStartNow.
const nightMapHome = 'nightMapHome';
const mapHomeStartGame = 'mapHomeStartGame';
const mapHomeWaitBar = 'mapHomeWaitBar';
const mapHomeVoteStrip = 'mapHomeVoteStrip';
const mapHomeNextCard = 'mapHomeNextCard';

/// The bumper round only, so the picked game opens without a puzzle.
const _bumperOnly = {'bumperRound'};

/// A City Rush night's settings for the cases here.
NightSettings _city(NightPicker picker) =>
    NightSettings(picker: picker, length: NightLength.five, cityRush: true, pool: _bumperOnly);

/// Plays game 1 to the stop, step by step so the pacing the flow asks for is on record; returns with the stop running.
Future<void> _playToStop(CityRig rig) async {
  final flow = rig.container.read(nightFlowControllerProvider)!;
  flow.startNow();
  rig.container
      .read(partyNightProvider.notifier)
      .recordRound(rig.solo({for (final (i, id) in rig.seats.indexed) id: 9 - i}));
  flow.roundEnded();
  expect(rig.scheduler.asked.last, const NightPacing().results, reason: 'the results wait as today');
  flow.next();
  expect(flow.flow.stage, NightStage.scoreboard);
  expect(rig.scheduler.asked.last, const NightPacing().scoreboard, reason: 'the scoreboard waits 8 s as today');
  flow.next();
  await rig.t.until(() => flow.isStopActive);
}

/// Every seat saves, the stop closes and its reveal plays out (the rig's own steps, for the stop of game 1).
Future<void> _finishStop(CityRig rig) => rig.finishStop(1, picks: everyoneSaves(rig));

/// How many times round [round] was started in [flow].
int _starts(NightFlowController flow, int round) =>
    flow.events.whereType<NightRoundStarted>().where((e) => e.round == round).length;

void main() {
  systestWidgets('MH7: timing as today: results wait, scoreboard 8 s, stop, how-to 6 s, auto-start opens the game', (
    tester,
  ) async {
    final rig = await openTv(tester, 3, picker: NightPicker.shuffle, overrides: gameScreenOverrides());
    rig.container.read(nightSettingsProvider.notifier).update(_city(NightPicker.shuffle));
    final flow = rig.container.read(nightFlowControllerProvider)!;
    const pacing = NightPacing();
    expect(pacing.scoreboard + pacing.howTo, lessThan(NightPacing.maxGap), reason: 'the gap stays under maxGap');
    expect(pacing.isPlayable, isTrue);

    await _playToStop(rig);
    expect(flow.flow.stage, NightStage.scoreboard, reason: 'the flow stays at the scoreboard while the stop runs');
    await _finishStop(rig);
    expect(flow.flow.stage, NightStage.howTo, reason: 'the stop ends in round 2\'s how-to card');
    expect(rig.scheduler.asked.last, pacing.howTo, reason: 'the how-to card waits 6 s as today');
    await tester.pump();
    expect(find.byType(GameScreen), findsNothing, reason: 'nothing opens before the how-to wait is over');

    rig.scheduler.fires.last();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(flow.flow.stage, NightStage.round, reason: 'the auto-start starts round 2');
    expect(flow.flow.round, 2);
    expect(find.byType(GameScreen), findsOneWidget, reason: 'and opens the picked game');
    expect(_starts(flow, 2), 1);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  systestWidgets('MH7: Start game N is not there before the stop ends and starts the picked game once after', (
    tester,
  ) async {
    final rig = await openTv(tester, 3, picker: NightPicker.shuffle, overrides: gameScreenOverrides());
    rig.container.read(nightSettingsProvider.notifier).update(_city(NightPicker.shuffle));
    final flow = rig.container.read(nightFlowControllerProvider)!;

    expect(key(mapHomeStartGame), findsNothing, reason: 'no button before the first game is played');
    await _playToStop(rig);
    await tester.pump();
    expect(key(nightMapHome), findsOneWidget, reason: 'a City Rush night is on the map home');
    expect(key(mapHomeStartGame), findsNothing, reason: 'never during the stop: Start would skip it');
    expect(key(mapHomeWaitBar), findsNothing, reason: 'the wait bar is for the how-to card');

    await _finishStop(rig);
    await tester.pump();
    expect(key(mapHomeStartGame), findsOneWidget, reason: 'it appears when the stop ends');
    expect(tester.widget<HostButton>(key(mapHomeStartGame)).label, 'Start game 2');
    expect(tester.widget<Text>(key('mapHomeNext')).data, startsWith('Next: '), reason: 'the line names the game');
    expectNoTileUnder(tester, {'the next line': key('mapHomeNext'), 'Start game': key(mapHomeStartGame)});
    expect(key(mapHomeWaitBar), findsOneWidget);
    final empty = tester.getSize(key(mapHomeWaitBar)).width;
    await tester.pump(const Duration(seconds: 3));
    final half = tester.getSize(key(mapHomeWaitBar)).width;
    await tester.pump(const Duration(seconds: 3));
    final full = tester.getSize(key(mapHomeWaitBar)).width;
    expect(half, greaterThan(empty), reason: 'the bar fills over the how-to wait');
    expect(full, greaterThan(half));

    await tester.tap(key(mapHomeStartGame));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(flow.flow.stage, NightStage.round, reason: 'it starts at once');
    expect(flow.flow.round, 2);
    expect(find.byType(GameScreen), findsOneWidget);
    expect(_starts(flow, 2), 1, reason: 'once');
    expect(key(mapHomeStartGame), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  systestWidgets('MH7: a stop that ends while the night is paused shows no Start game N until it resumes', (
    tester,
  ) async {
    final rig = await openTv(tester, 3, picker: NightPicker.shuffle, overrides: gameScreenOverrides());
    rig.container.read(nightSettingsProvider.notifier).update(_city(NightPicker.shuffle));
    final flow = rig.container.read(nightFlowControllerProvider)!;
    await _playToStop(rig);
    expect(flow.pause(), isTrue, reason: 'a pause at the stop is held');

    await _finishStop(rig);
    await tester.pump();
    expect(flow.flow.stage, NightStage.scoreboard, reason: 'the held stop does not move the night on');
    expect(key(nightMapHome), findsOneWidget);
    expect(key(mapHomeStartGame), findsNothing, reason: 'Start would be a no-op while held, and the game would open');
    expect(find.byType(GameScreen), findsNothing);

    expect(flow.resume(), isTrue);
    // The controller tells nobody that it moved on, so the way on looks at the flow every 100 ms; give it that long.
    await tester.pump(const Duration(milliseconds: 200));
    expect(flow.flow.stage, NightStage.howTo);
    expect(key(mapHomeStartGame), findsOneWidget, reason: 'it comes with the how-to card');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  systestWidgets('MH8: the vote strip keeps one height before, during and after the vote, and the winner starts', (
    tester,
  ) async {
    final rig = await openTv(tester, 3, picker: NightPicker.vote, overrides: gameScreenOverrides());
    rig.container.read(nightSettingsProvider.notifier).update(_city(NightPicker.vote));
    final votes = rig.container.read(nightVoteProvider.notifier);
    final flow = rig.container.read(nightFlowControllerProvider)!;
    votes.cancel();
    await _playToStopQuietly(rig, flow);
    await tester.pump();

    expect(key(nightMapHome), findsOneWidget);
    expect(key(mapHomeVoteStrip), findsOneWidget, reason: 'the strip has its place before any vote');
    final before = tester.getSize(key(mapHomeVoteStrip)).height;
    expect(before, greaterThan(0));

    final run = votes.run(2);
    await rig.t.until(() => rig.t.phones.every((p) => p.offers.isNotEmpty && p.offers.last.round == 2));
    await tester.pump();
    expect(tester.getSize(key(mapHomeVoteStrip)).height, before, reason: 'the same height while the vote is open');
    expect(find.descendant(of: key(mapHomeVoteStrip), matching: find.text('Vote on your phones!')), findsOneWidget);
    final offered = rig.container.read(nightVoteProvider)!.offered;
    final winner = offered.length - 1;
    rig.t.phones[0].vote(winner);
    rig.t.phones[1].vote(winner);
    if (offered.length > 1) rig.t.phones[2].vote(0);
    await rig.t.elapse(const Duration(seconds: 6));
    await run;
    await tester.pump();
    expect(rig.container.read(nightVoteProvider)!.result, isNotNull, reason: 'the vote has settled');
    expect(
      find.descendant(of: key(mapHomeVoteStrip), matching: find.textContaining(RegExp('wins!|by luck!'))),
      findsOne,
    );
    expect(tester.getSize(key(mapHomeVoteStrip)).height, before, reason: 'and the same height with the winner shown');

    flow.next();
    await rig.t.until(() => flow.isStopActive);
    await _finishStop(rig);
    await tester.pump();
    expect(tester.getSize(key(mapHomeVoteStrip)).height, before, reason: 'and after, at the how-to card');
    await tester.tap(key(mapHomeStartGame));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(flow.flow.round, 2);
    expect(rig.container.read(nightPickProvider)!.variant.id, offered[winner].id, reason: 'the winner starts');
    expect(find.byType(GameScreen), findsOneWidget);
    expect(_starts(flow, 2), 1);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  systestWidgets('MH11: the host phone between games shows the rail, the next game and Start game N, once', (
    tester,
  ) async {
    final rig = await CityRig.open(
      tester,
      remotePhones: 3,
      picker: NightPicker.shuffle,
      mount: true,
      overrides: gameScreenOverrides(),
    );
    rig.container.read(nightSettingsProvider.notifier).update(_city(NightPicker.shuffle));
    final flow = rig.container.read(nightFlowControllerProvider)!;
    await _playToStop(rig);
    await _finishStop(rig);
    await tester.pump();

    expect(key(nightMapHome), findsOneWidget, reason: 'the host phone\'s home between games is the map');
    expect(key('mapShopRail'), findsOneWidget, reason: 'the rail stays, with Bolts');
    expect(key('railBolts'), findsOneWidget);
    expect(key('railDots'), findsOneWidget, reason: 'the dots open the host menu');
    expect(key('railTimer'), findsNothing, reason: 'no timer between games');
    expect(rig.container.read(mapScreenProvider), isTrue, reason: 'a map screen: the phone\'s top bar strip is gone');
    for (final id in rig.seats) {
      expect(key('hostHomeChip-$id'), findsOneWidget, reason: 'a rank chip for $id');
    }
    expect(tester.widget<Text>(key('mapHomeStartsIn')).data, 'Starts in 6 s', reason: 'today\'s auto-start wait');
    expect(key(mapHomeNextCard), findsOneWidget, reason: 'P3: the next game in the rail');
    expect(find.descendant(of: key(mapHomeNextCard), matching: find.textContaining('Next: ')), findsOneWidget);
    expect(key(mapHomeWaitBar), findsOneWidget);
    expect(key('nightShapeRace'), findsNothing, reason: 'the night picks, so no game buttons');
    await tester.tap(key(mapHomeStartGame));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(GameScreen), findsOneWidget);
    expect(_starts(flow, 2), 1, reason: 'a tap starts it once');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  systestWidgets('MH11: with the host picking, the host phone shows the two game buttons and a tap starts one once', (
    tester,
  ) async {
    final rig = await CityRig.open(tester, remotePhones: 3, mount: true, overrides: gameScreenOverrides());
    rig.container.read(nightSettingsProvider.notifier).update(_city(NightPicker.host));
    final flow = rig.container.read(nightFlowControllerProvider)!;
    await _playToStop(rig);
    await _finishStop(rig);
    await tester.pump();

    expect(key(nightMapHome), findsOneWidget);
    expect(key('mapShopRail'), findsOneWidget, reason: 'P3b: the same rail, with Bolts');
    expect(key('railBolts'), findsOneWidget);
    expect(key(mapHomeNextCard), findsNothing, reason: 'the host picks: no next-game card');
    expect(key('nightShapeRace'), findsOneWidget, reason: 'P3b: the two game buttons');
    expect(key('nightBumper'), findsOneWidget);
    expect(key(mapHomeStartGame), findsNothing, reason: 'the host picks, so there is no Start game N');
    await tester.tap(key('nightBumper'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(GameScreen), findsOneWidget);
    expect(_starts(flow, 2), 1, reason: 'a tap on a game starts it once');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  systestWidgets('MH11: the host phone\'s final scores crown the champions with the reason and offer Back to games', (
    tester,
  ) async {
    final rig = await CityRig.open(tester, remotePhones: 3, mount: true, overrides: gameScreenOverrides());
    for (var game = 1; game <= 5; game++) {
      await playGame(rig, game);
      await rig.finishStop(game, picks: everyoneSaves(rig));
    }
    await tester.pump(const Duration(milliseconds: 100));
    final night = rig.container.read(partyNightProvider)!;
    final outcome = finalOutcome(night, rig.night, rig.container.read(gamePlayersProvider));

    expect(key(nightMapHome), findsOneWidget);
    expect(key('mapShopRail'), findsOneWidget);
    expect(
      find.descendant(of: key('mapHomeCrownLine'), matching: find.text(outcome.reason!), matchRoot: true),
      findsOne,
    );
    expect(
      key('nightCrown-${outcome.champions.first}'),
      findsOneWidget,
      reason: 'the crown stands on a champion\'s chip',
    );
    expect(key('nightBackToGames'), findsOneWidget, reason: 'the one button, as today');
    expect(key(mapHomeStartGame), findsNothing);
    expect(key('nightShapeRace'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  systestWidgets('MH13: a Quick night shows today\'s points scoreboard and footer, not the map home', (tester) async {
    final t = await openSystest(
      tester,
      picker: NightPicker.shuffle,
      overrides: [toyTvProvider.overrideWithValue(true)],
    );
    t.container
        .read(nightSettingsProvider.notifier)
        .update(const NightSettings(picker: NightPicker.shuffle, pool: _bumperOnly));
    await t.addPhone('phone-1');
    await t.addPhone('phone-2');
    t.container.read(partyNightProvider.notifier).start(length: NightLength.three, awards: threeAwards);
    t.recordRound({'phone-1': 7, 'phone-2': 3});
    await mountInDevice(tester, t.container, tvDevice);
    await tester.pump(const Duration(milliseconds: 300));

    expect(key('nightScoreboard'), findsOneWidget, reason: 'the points card');
    expect(key(nightMapHome), findsNothing, reason: 'a Quick night has no map home');
    for (final id in ['phone-1', 'phone-2']) {
      expect(key('nightRow-$id'), findsOneWidget);
      expect(key('nightRoundPoints-$id'), findsOneWidget, reason: 'the round\'s points beside $id');
    }
    expect(
      find.descendant(of: key('nightNextText'), matching: find.textContaining('Next: '), matchRoot: true),
      findsOne,
    );
    expect(key('nightStartNow'), findsOneWidget, reason: 'today\'s footer');
    expect(key(mapHomeStartGame), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

/// Game 1 played to its scoreboard (the flow's own steps, as [_playToStop] does) and the stop left to the test.
Future<void> _playToStopQuietly(CityRig rig, NightFlowController flow) async {
  flow.startNow();
  rig.container
      .read(partyNightProvider.notifier)
      .recordRound(rig.solo({for (final (i, id) in rig.seats.indexed) id: 9 - i}));
  flow
    ..roundEnded()
    ..next();
  expect(flow.flow.stage, NightStage.scoreboard);
}
