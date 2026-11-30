import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/game_kit.dart' show RoundResult;
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/city/gate_round.dart' show gateCardPrefix;
import 'package:party_host/src/city/rules.dart';
import 'package:party_host/src/city/stop_cards.dart';
import 'package:party_host/src/city/stop_reveal_steps.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:party_host/src/night/night_settings.dart';

import '../support/all_looks.dart';
import '../support/night_harness.dart';
import 'systest_support.dart';

/// The landscape phone-host frame (owner, Nov 28): 1200x540 frame px drawn at 0.667.
const _frame = Size(1200, 540);
const _frameScale = 0.667;

const _phoneA = 'phone-a';
const _phoneB = 'phone-b';

/// The rounds of a City Rush night.
const _nightRounds = 5;

/// The gate game of the night (CityRules.gateGame) and the team round of this night's script.
const _gateRound = 3;
const _teamRound = 2;

/// The least the reveal waits on the night's schedule, in ms (the hold of a stop with no tiles to show).
const _revealHoldMinMs = 3000;

/// A scheduler the test fires by hand, so no test waits in real time.
final class _Scheduler {
  final List<Duration> asked = [];
  final List<void Function()> fires = [];

  Timer schedule(Duration after, void Function() fire) {
    asked.add(after);
    fires.add(fire);
    return _NoTimer();
  }
}

final class _NoTimer implements Timer {
  @override
  void cancel() {}

  @override
  bool get isActive => false;

  @override
  int get tick => 0;
}

/// A host with a host-phone local player and two phones playing a City Rush night, drawn in the landscape frame.
final class _Rig {
  _Rig(this.t, this.scheduler, this.localId);

  final Systest t;
  final _Scheduler scheduler;
  final String localId;

  /// The Bolts every seat should hold, kept by hand from the rules and the reveals.
  final expected = <String, int>{};

  ProviderContainer get container => t.container;
  CityNight get night => container.read(cityNightProvider)!;
  List<String> get seats => [localId, _phoneA, _phoneB];

  /// Bolts the rules pay place [place] of game [game] in a solo round of three players, by hand.
  int placeBolts(int place, int game) =>
      CityRules.standard.placementBolts[place - 1] * (game == _nightRounds ? CityRules.standard.lastGameMultiplier : 1);

  /// Records [result] as game [game] on the night and the flow, and runs the flow to the stop's start.
  Future<void> play(RoundResult result) async {
    final flow = container.read(nightFlowControllerProvider)!;
    flow.startNow();
    container.read(partyNightProvider.notifier).recordRound(result);
    flow
      ..roundEnded()
      ..next()
      ..next();
    await t.until(() => container.read(cityStopProvider) != null);
  }

  /// Adds the paid [bolts] of the game to the hand-kept totals.
  void pay(Map<String, int> bolts) {
    for (final entry in bolts.entries) {
      expected[entry.key] = (expected[entry.key] ?? 0) + entry.value;
    }
  }

  /// Every seat picks Build when it holds a Build's Bolts and has a tile to lay, else Save; closes the round and
  /// plays the reveal out. Returns the reveals.
  Future<List<StopReveal>> finishStop(int round) async {
    final cost = night.rules.tileCost;
    final stopRound = container.read(cityStopProvider)!.controller.round!;
    for (final id in seats) {
      final isBuild = night.bolts(id) >= cost && night.tilesLeft(id) > 0;
      await pickCard(id, round, isBuild ? stopBuildId : stopSaveId);
    }
    await t.until(() => stopRound.lockedIds.length == seats.length);
    stopRound.close();
    await t.until(() => container.read(cityStopProvider)?.reveal != null);
    final reveals = container.read(cityStopProvider)!.reveal!;
    for (final reveal in reveals) {
      final spent = reveal.openedGate ? cost : reveal.builds * cost;
      pay({reveal.playerId: reveal.saved ? night.rules.saveBonus : -spent});
    }
    final shown = container.read(cityStopProvider)!;
    final before = shown.before;
    final after = shown.after;
    if (before == null || after == null) fail('a shown reveal carries the boards before and after the stop');
    final steps = revealSteps(before: before, after: after, reveal: reveals);
    expect(scheduler.asked.last, Duration(milliseconds: max(_revealHoldMinMs, revealHoldFor(steps))));
    scheduler.fires.last();
    await t.until(() => container.read(cityStopProvider) == null);
    return reveals;
  }

  /// Seat [id] picks card [cardId] of the stop of [round] and locks it: the local player on the panel, a phone by
  /// the vote it was offered.
  Future<void> pickCard(String id, int round, String cardId) async {
    final controllerRound = container.read(cityStopProvider)!.controller.round!;
    // The rig's phones sit on the in-process link, so the host counts them as own players of the host screen: they are
    // offered no choice by message and pick on the panel like the local player.
    final onHostScreen = container.read(gamePlayersProvider).any((p) => p.id == id && (p.local || p.ownPlayer));
    if (onHostScreen) {
      controllerRound.pick(id, pickId: cardId, locked: true);
      return;
    }
    final phone = t.phones.firstWhere((p) => p.id == id);
    await t.until(() => phone.offers.isNotEmpty && phone.offers.last.round == round);
    phone.vote(phone.offers.last.cards.indexWhere((c) => c.id == cardId));
  }

  /// The gate winner, the host phone's player, picks [rival] in the pick round and the build round follows.
  Future<void> gatePick(String rival) async {
    final controller = container.read(cityStopProvider)!.controller;
    final pick = controller.round!;
    expect(pick.players, [localId], reason: 'only the gate winner is asked');
    pick.pick(localId, pickId: '$gateCardPrefix$rival', locked: true);
    pick.close();
    await t.until(() => controller.round != pick);
  }

  /// Mounts the scoreboard screen over the night in the landscape frame, in [look].
  Future<void> mount(WidgetTester tester) async {
    tester.view.physicalSize = _frame;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: ToyStillSky(child: _FramedApp()),
      ),
    );
    await tester.pump();
  }
}

class _FramedApp extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = ref.watch(toyLookProvider);
    return ToyLookScope(
      look: look,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: toyTheme(look),
        home: HostFrameInfo(
          scale: _frameScale,
          frame: _frame,
          child: SizedBox.fromSize(size: _frame, child: const NightScoreboardScreen()),
        ),
      ),
    );
  }
}

/// A solo round with [points] by player id, the first of them the winner.
RoundResult _solo(Map<String, int> points) => roundResult(points: points, winners: {points.keys.first});

Future<_Rig> _openRig(WidgetTester tester, HostLook look, {DiskPrefs? prefs, bool isNewNight = true}) async {
  final scheduler = _Scheduler();
  final t = await openSystest(
    tester,
    prefs: prefs,
    overrides: [
      nightScheduleProvider.overrideWithValue(scheduler.schedule),
      if (look == HostLook.tv) toyTvProvider.overrideWithValue(true),
    ],
  );
  t.container
      .read(nightSettingsProvider.notifier)
      .update(const NightSettings(length: NightLength.five, cityRush: true));
  final local = t.host.addLocalPlayer(nickname: 'Keys');
  await t.addPhone(_phoneA);
  await t.addPhone(_phoneB);
  final rig = _Rig(t, scheduler, local.id);
  if (isNewNight) {
    t.container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
    rig.pay({for (final id in rig.seats) id: 0});
  }
  await rig.mount(tester);
  return rig;
}

void main() {
  for (final look in HostLook.values) {
    systestWidgets('a whole City Rush night on the landscape phone frame pays each round once, $look', (tester) async {
      final rig = await _openRig(tester, look);
      final [l, a, b] = rig.seats;
      final night = rig.night;
      expect(night.rules.gateGame, _gateRound);

      // Round 1: a solo round, L 1st, A 2nd, B 3rd.
      await rig.play(_solo({l: 3, a: 2, b: 1}));
      rig.pay({l: rig.placeBolts(1, 1), a: rig.placeBolts(2, 1), b: rig.placeBolts(3, 1)});
      expect(night.gamesPlayed, 1);
      for (final id in rig.seats) {
        expect(night.bolts(id), rig.expected[id], reason: 'round 1 pay of $id');
      }
      await rig.finishStop(1);

      // Round 2: a team round, A and B beat L.
      await rig.play(RoundResult(game: 'puzzle', winners: {a, b}, isTeam: true));
      rig.pay({l: teamLoserBolts, a: teamWinnerBolts, b: teamWinnerBolts});
      expect(night.gamesPlayed, _teamRound);
      await rig.finishStop(_teamRound);

      // Round 3, the gate game: L wins outright and picks A as the rival.
      await rig.play(_solo({l: 3, b: 2, a: 1}));
      rig.pay({l: rig.placeBolts(1, 3), b: rig.placeBolts(2, 3), a: rig.placeBolts(3, 3)});
      expect(night.board.gate, isNull);
      await rig.gatePick(a);
      final gate = night.board.gate!;
      expect(gate.roadId, night.tokenOf(a)!.roadId, reason: 'the gate stands on the rival\'s road');
      await rig.finishStop(_gateRound);
      expect(night.board.gate!.tileIndex, gate.tileIndex, reason: 'the gate was placed once and stays');

      // Rounds 4 and 5 (the last pays double).
      await rig.play(_solo({a: 3, b: 2, l: 1}));
      rig.pay({a: rig.placeBolts(1, 4), b: rig.placeBolts(2, 4), l: rig.placeBolts(3, 4)});
      await rig.finishStop(4);
      await rig.play(_solo({b: 3, a: 2, l: 1}));
      rig.pay({b: rig.placeBolts(1, _nightRounds), a: rig.placeBolts(2, _nightRounds), l: rig.placeBolts(3, 5)});
      for (final id in rig.seats) {
        expect(find.byKey(Key('nightCrown-$id')), findsNothing, reason: 'no crown before the last stop is committed');
      }
      await rig.finishStop(_nightRounds);
      await tester.pump();

      // The crown goes to the City Rush champion, closest to the Plaza, not to the most points.
      expect(night.champions(), isNotEmpty);
      for (final id in rig.seats) {
        expect(
          find.byKey(Key('nightCrown-$id')),
          night.champions().contains(id) ? findsOneWidget : findsNothing,
          reason: 'the crown of $id follows the City Rush champions ${night.champions()}',
        );
      }

      expect(night.gamesPlayed, _nightRounds);
      for (final id in rig.seats) {
        expect(night.bolts(id), rig.expected[id], reason: 'the Bolts of $id after the night, by hand');
      }
      expect(rig.container.read(partyNightProvider)!.isOver, isTrue);
      expect(night.champions(), isNotEmpty, reason: 'the champion is decided');
      expect(night.board.gate!.tileIndex, gate.tileIndex, reason: 'no second gate');
      expect(tester.takeException(), isNull);
    });
  }

  systestWidgets('a host restart with the stop open resumes the stop from its start and pays no round twice', (
    tester,
  ) async {
    final dir = await tester.runAsync(() => Directory.systemTemp.createTemp('thumb_city_frame_'));
    if (dir == null) fail('no temp directory');
    addTearDown(() => dir.deleteSync(recursive: true));
    final first = await _openRig(tester, HostLook.menu, prefs: DiskPrefs(dir));
    final [l, a, b] = first.seats;
    await first.play(_solo({l: 3, a: 2, b: 1}));
    first.pay({l: first.placeBolts(1, 1), a: first.placeBolts(2, 1), b: first.placeBolts(3, 1)});
    await first.finishStop(1);
    await first.play(_solo({a: 3, l: 2, b: 1}));
    first.pay({a: first.placeBolts(1, 2), l: first.placeBolts(2, 2), b: first.placeBolts(3, 2)});
    // The stop of round 2 is open and L has locked a pick: nothing of it is applied or saved yet.
    await first.pickCard(l, 2, stopBuildId);
    final before = {for (final id in first.seats) id: first.night.bolts(id)};
    final builtBefore = {for (final id in first.seats) id: first.night.tilesBuilt(id)};
    expect(before, first.expected, reason: 'the pre-restart Bolts match the hand count');

    // The host restarts: the first host is closed (its server, host, phones and container are let go, so its
    // timers stop) before a new server, container and prefs open on the same directory.
    await tester.pumpWidget(const SizedBox.shrink());
    await first.t.close();
    final second = await _openRig(tester, HostLook.menu, prefs: DiskPrefs(dir), isNewNight: false);
    final night = second.night;
    expect(night.gamesPlayed, 2, reason: 'the night loads from the save');
    expect({for (final id in second.seats) id: night.bolts(id)}, before, reason: 'no lost or double payout');
    expect({for (final id in second.seats) id: night.tilesBuilt(id)}, builtBefore);
    expect(second.container.read(partyNightProvider)!.round, 2);
    second.pay(before);
    expect(second.container.read(cityStopProvider), isNull, reason: 'the open stop is not running after the restart');

    // The flow resumes at round 2's scoreboard: its next step runs the stop again, from its start.
    final flow = second.container.read(nightFlowControllerProvider)!;
    flow.next();
    await second.t.until(() => second.container.read(cityStopProvider) != null);
    expect(second.container.read(cityStopProvider)!.controller.roundNumber, 2, reason: 'stop of round 2 runs again');
    expect(second.container.read(cityStopProvider)!.controller.lockedIds, isEmpty, reason: 'the earlier pick is gone');
    await second.finishStop(2);
    for (final id in second.seats) {
      expect(night.bolts(id), second.expected[id], reason: 'the stop paid once for $id');
    }

    await second.play(_solo({b: 3, l: 2, a: 1}));
    second.pay({b: second.placeBolts(1, 3), l: second.placeBolts(2, 3), a: second.placeBolts(3, 3)});
    expect(night.gamesPlayed, _gateRound);
    for (final id in second.seats) {
      expect(night.bolts(id), second.expected[id], reason: 'round 3 paid once for $id');
    }
    expect(tester.takeException(), isNull);
    // Round 3's stop is open: the screen comes down before the host lets go of the night.
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
