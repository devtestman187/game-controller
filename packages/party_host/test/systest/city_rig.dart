import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/game_kit.dart' show RoundResult;
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/city/gate_round.dart' show gateCardPrefix, gateRivals;
import 'package:party_host/src/city/rules.dart';
import 'package:party_host/src/city/rules.dart' as rules;
import 'package:party_host/src/city/stop_cards.dart';
import 'package:party_host/src/city/stop_reveal_steps.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:party_host/src/night/night_flow.dart' show NightStage;
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:protocol/protocol.dart' show ChoicePickMessage, ChoicesMessage;
import 'package:test_game/test_game.dart' show ArenaMapLibrary;

import '../support/all_looks.dart';
import '../support/night_harness.dart';
import 'systest_support.dart';

/// The landscape phone-host frame (owner, Nov 28): 1200x540 frame px drawn at 0.667.
const _frame = Size(1200, 540);
const _frameScale = 0.667;

/// The least the reveal waits on the night's schedule, in ms (the hold of a stop with no tiles to show).
const _revealHoldMinMs = 3000;

/// A scheduler the test fires by hand, so no test waits in real time.
final class CityScheduler {
  /// The delay of every timer the night asked for, oldest first.
  final List<Duration> asked = [];

  /// The callback of every timer the night asked for, oldest first.
  final List<void Function()> fires = [];

  /// The night's schedule hook: records the timer and never fires it.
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

/// A host with real WebSocket phones (and maybe a local player) playing a City Rush night.
final class CityRig {
  CityRig._(this.t, this.scheduler, this.localId, this.phoneIds);

  /// The system test: the real host server, its phones and the providers.
  final Systest t;

  /// The scheduler the rig fires by hand.
  final CityScheduler scheduler;

  /// The id of the host's local player, or null on a host with none.
  final String? localId;

  /// The ids of the remote phones, `phone-1` up.
  final List<String> phoneIds;

  /// The Bolts every seat should hold, kept by hand from the rules and the reveals.
  final expected = <String, int>{};

  /// Opens a host, [remotePhones] phones over a WebSocket and a local player when [localPlayer]; starts a night when
  /// [isNewNight] and draws the scoreboard screen in the landscape frame when [mount].
  static Future<CityRig> open(
    WidgetTester tester, {
    int remotePhones = 2,
    bool localPlayer = true,
    HostLook look = HostLook.menu,
    DiskPrefs? prefs,
    bool isNewNight = true,
    NightPicker picker = NightPicker.host,
    NightLength length = NightLength.five,
    bool mount = false,
    ArenaMapLibrary? maps,
    List<Override> overrides = const [],
  }) async {
    final scheduler = CityScheduler();
    final t = await openSystest(
      tester,
      picker: picker,
      prefs: prefs,
      webSocket: true,
      maps: maps,
      overrides: [
        nightScheduleProvider.overrideWithValue(scheduler.schedule),
        if (look == HostLook.tv) toyTvProvider.overrideWithValue(true),
        ...overrides,
      ],
    );
    t.container
        .read(nightSettingsProvider.notifier)
        .update(NightSettings(picker: picker, length: length, cityRush: true));
    final localId = localPlayer ? t.host.addLocalPlayer(nickname: 'Keys').id : null;
    final ids = [for (var i = 1; i <= remotePhones; i++) 'phone-$i'];
    for (final id in ids) {
      await t.addPhone(id);
    }
    final rig = CityRig._(t, scheduler, localId, ids);
    if (isNewNight) {
      t.container.read(partyNightProvider.notifier).start(length: length, awards: threeAwards);
      rig.pay({for (final id in rig.seats) id: 0});
    }
    if (mount) await rig._mount(tester);
    return rig;
  }

  /// The providers of the host.
  ProviderContainer get container => t.container;

  /// The City Rush night.
  CityNight get night => container.read(cityNightProvider)!;

  /// Every seat: the local player first, then the phones.
  List<String> get seats => [?localId, ...phoneIds];

  /// Adds the paid [bolts] of the game to the hand-kept totals.
  void pay(Map<String, int> bolts) {
    for (final entry in bolts.entries) {
      expected[entry.key] = (expected[entry.key] ?? 0) + entry.value;
    }
  }

  /// Bolts the rules pay place [place] of game [game] in a solo round, by hand (the last game of a five-game night
  /// pays double).
  int placeBolts(int place, int game) =>
      CityRules.standard.placementBolts[place - 1] *
      (game == night.rules.nightGames ? CityRules.standard.lastGameMultiplier : 1);

  /// A solo round with [points] by player id, the first of them the winner.
  RoundResult solo(Map<String, int> points) => roundResult(points: points, winners: {points.keys.first});

  /// Records [result] as a game on the night and the flow, and runs the flow to the stop's start.
  ///
  /// [atMapHome] (default none) runs once for each map home this game passes, awaited, before the flow step that leaves
  /// it: the how-to card of a game after the first (before the round starts) and the scoreboard (before its stop starts).
  Future<void> play(RoundResult result, {Future<void> Function()? atMapHome}) async {
    final flow = container.read(nightFlowControllerProvider)!;
    if (flow.flow.stage == NightStage.howTo) await atMapHome?.call();
    flow.startNow();
    container.read(partyNightProvider.notifier).recordRound(result);
    flow
      ..roundEnded()
      ..next();
    await atMapHome?.call();
    flow.next();
    await t.until(() => container.read(cityStopProvider) != null);
  }

  /// Every seat picks (by [picks], seat id to card id; else Build when it holds a Build's Bolts and has a tile to
  /// lay, else Save), closes the round and plays the reveal out. A phone's pick goes over the wire. Returns the reveals.
  Future<List<StopReveal>> finishStop(int round, {Map<String, String> picks = const {}}) async {
    final cost = night.rules.tileCost;
    final stopRound = container.read(cityStopProvider)!.controller.round!;
    for (final id in seats) {
      final isBuild = night.bolts(id) >= cost && night.tilesLeft(id) > 0;
      await pickCard(id, round, picks[id] ?? (isBuild ? stopBuildId : stopSaveId));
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
    expectSync(scheduler.asked.last, Duration(milliseconds: max(_revealHoldMinMs, revealHoldFor(steps))));
    scheduler.fires.last();
    await t.until(() => container.read(cityStopProvider) == null);
    return reveals;
  }

  /// Seat [id] picks card [cardId] of the stop of [round] and locks it: the local player on the panel, a phone by the
  /// vote it was offered (it waits for that offer first).
  Future<void> pickCard(String id, int round, String cardId) async {
    if (id == localId) {
      container.read(cityStopProvider)!.controller.round!.pick(id, pickId: cardId, locked: true);
      return;
    }
    final phone = _phone(id);
    await t.voteWhenOffered(phone, round, cardId);
  }

  /// The gate winner [winner] picks [rival] in the pick round and the build round follows: the local winner on the
  /// panel, a remote winner by the vote on the gate offer (its cards start with the gate prefix).
  Future<void> gatePick(String winner, String rival) async {
    final controller = container.read(cityStopProvider)!.controller;
    final pick = controller.round!;
    expectSync(pick.players, [winner], reason: 'only the gate winner is asked');
    final cardId = '$gateCardPrefix$rival';
    if (winner == localId) {
      pick.pick(winner, pickId: cardId, locked: true);
    } else {
      final phone = _phone(winner);
      await t.until(() => phone.offers.any((o) => o.cards.any((c) => c.id.startsWith(gateCardPrefix))));
      final offer = phone.offers.lastWhere((o) => o.cards.any((c) => c.id.startsWith(gateCardPrefix)));
      phone.client.sendChoicePick(ChoicePickMessage(round: offer.round, pick: cardId, locked: true));
      await t.until(() => pick.lockedIds.contains(winner));
    }
    pick.close();
    await t.until(() => controller.round != pick);
  }

  SystestPhone _phone(String id) => t.phones.firstWhere((p) => p.id == id);

  Future<void> _mount(WidgetTester tester) async {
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

/// The game of the night that offers the gate.
const _gateRound = 3;

/// The games of a five-game night.
const _nightRounds = 5;

/// A solo round in which the seat [winnerIndex] places first and the others follow in seat order after it.
RoundResult _round(CityRig rig, int winnerIndex) {
  final n = rig.seats.length;
  return rig.solo({for (var k = 0; k < n; k++) rig.seats[(winnerIndex + k) % n]: n - k});
}

/// Bolts for [seat] after a round won by [winnerIndex], by the placement table.
int _bolts(CityRig rig, String seat, int winnerIndex, int game) {
  final n = rig.seats.length;
  final place = (rig.seats.indexOf(seat) - winnerIndex) % n + 1;
  return rules.placementBolts(place, isLastGame: game == _nightRounds, rules: rig.night.rules);
}

/// Plays a whole five-game night on a TV host with [phones] remote phones and no local player, with the Arena maps
/// [maps] (the repo's data files by default), the scoreboard drawn when [mount] and [overrides] for the host's providers.
/// Returns the crowned seat.
Future<String> playWholeNight(
  WidgetTester tester,
  int phones, {
  ArenaMapLibrary? maps,
  bool mount = false,
  List<Override> overrides = const [],
  void Function(ProviderContainer container)? onOpen,
  Future<void> Function(int game)? afterPay,
  bool Function()? pauseWhile,
  Future<void> Function(int game)? atMapHome,
  NightPicker picker = NightPicker.host,
}) async {
  final rig = await CityRig.open(
    tester,
    remotePhones: phones,
    localPlayer: false,
    look: HostLook.tv,
    picker: picker,
    maps: maps,
    mount: mount,
    overrides: overrides,
  );
  // Hooks for a device night that watches the host (the Godot night): [onOpen] gets the host's container once the night
  // is open, [afterPay] runs after each game's pay, and [atMapHome] runs at each map home (see CityRig.play). All default
  // to nothing.
  onOpen?.call(rig.container);
  // [pauseWhile] holds while another activity is in front of Flutter: settle then skips every pump (see Systest).
  rig.t.pauseWhile = pauseWhile;
  final seats = rig.seats;
  expectSync(rig.localId, isNull);
  expectSync(seats, hasLength(phones));
  final night = rig.night;

  CityStopState? shown;
  rig.container.listen(cityStopProvider, (_, state) {
    if (state?.reveal != null) shown = state;
  });
  final ids = seats.toSet();

  for (var game = 1; game <= _nightRounds; game++) {
    final winner = (game - 1) % seats.length;
    await rig.play(_round(rig, winner), atMapHome: atMapHome == null ? null : () => atMapHome(game));
    rig.pay({for (final id in seats) id: _bolts(rig, id, winner, game)});
    expectSync(night.gamesPlayed, game);
    for (final id in seats) {
      expectSync(night.bolts(id), rig.expected[id], reason: 'game $game pay of $id');
    }
    await afterPay?.call(game);
    if (game == _gateRound) {
      final gateWinner = seats[winner];
      final rival = gateRivals(night, gateWinner).first;
      await rig.gatePick(gateWinner, rival);
      final offer = rig.t.phones
          .firstWhere((p) => p.id == gateWinner)
          .offers
          .lastWhere((o) => o.cards.any((c) => c.id.startsWith(gateCardPrefix)));
      final expectedRivals = phones - 1 < ChoicesMessage.maxCards ? phones - 1 : ChoicesMessage.maxCards;
      expectSync(offer.cards, hasLength(expectedRivals), reason: 'the gate offer lists at most 6 rivals');
      expectSync(offer.cards.any((c) => c.id == '$gateCardPrefix$gateWinner'), isFalse, reason: 'no self gate');
      expectSync(night.board.gate?.roadId, night.tokenOf(rival)?.roadId, reason: 'the gate stands on the rival road');
    }
    final reveals = await rig.finishStop(game);
    final state = shown;
    shown = null;
    expectSync(state, isNotNull, reason: 'game $game: the reveal was shown');
    expectSync({for (final r in reveals) r.playerId}, ids, reason: 'game $game: every seat is in the reveal');
    expectSync(reveals, hasLength(phones));
    for (final CitySnapshot snapshot in [?state?.before, ?state?.after]) {
      expectSync({for (final t in snapshot.tokens) t.playerId}, ids, reason: 'game $game: every seat has a token');
    }
    for (final id in seats) {
      expectSync(night.bolts(id), rig.expected[id], reason: 'game $game Bolts of $id after the stop');
    }
  }

  for (final phone in rig.t.phones) {
    expectSync(phone.offers, isNotEmpty, reason: '${phone.id} was offered cards');
    for (final offer in phone.offers) {
      expectSync(offer.cards.length, inInclusiveRange(1, ChoicesMessage.maxCards), reason: '${phone.id} offer size');
    }
  }
  expectSync(rig.container.read(partyNightProvider)!.isOver, isTrue);
  expectSync(night.champions(), isNotEmpty);
  expectSync(tester.takeException(), isNull);
  return night.champions().first;
}
