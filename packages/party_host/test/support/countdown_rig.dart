import 'dart:async';

import 'package:connection/connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:game_assets/asset_manifest.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/city/stop_controller.dart';
import 'package:party_host/src/night/city_audio_provider.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:party_host/src/night/night_flow_controller.dart';
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:party_host/src/night/night_settings.dart';

import 'all_looks.dart';
import 'fake_city_audio_backend.dart';
import 'host_harness.dart';
import 'night_harness.dart';

/// The names of the seats, in order: the first is the host seat when a test gives the host one.
const countdownNames = ['Mia', 'Sam', 'Ava', 'Leo', 'Zed', 'Kim', 'Bo', 'Jo'];

/// The fake clock's start, in ms.
const _startMs = 1000;

/// Which seat, if any, sits at the host screen and gets the shop panel.
enum HostSeat {
  /// No local seat: every player is a remote phone.
  none,

  /// The TV host's keyboard player (`local`).
  tv,

  /// The host phone's own player (`ownPlayer`).
  phone,
}

/// The digits on the HUD's dial; on the host phone's map shop, which has no dial, the number of the rail's timer.
String dialText(WidgetTester tester) {
  final dial = find.byKey(const Key('stopTimer'));
  if (dial.evaluate().isNotEmpty) return tester.widget<Text>(dial).data!;
  return tester
      .widget<Text>(find.descendant(of: find.byKey(const Key('railTimer')), matching: find.byType(Text)).first)
      .data!;
}

/// The key of the host seat's Change (take the lock back) button: the TV's shop panel has one, the host phone's rail has Undo.
Key changeKey(HostSeat host) => Key(host == HostSeat.phone ? 'railUndo' : 'localShopChange');

/// The number of the "Building in" overlay, or null when it is not up.
String? overlayNumber(WidgetTester tester) {
  final digit = find.byKey(const Key('stopCountdownDigit'));
  return digit.evaluate().isEmpty ? null : tester.widget<Text>(digit).data;
}

/// How many times the "Building in" tick played on the fake sound player.
int tickCount() => sounds.played.where((name) => name == SoundKey.tick.eventName).length;

final class _NoTimer implements Timer {
  @override
  void cancel() {}

  @override
  bool get isActive => false;

  @override
  int get tick => 0;
}

/// A City Rush stop mounted in the real host screen with a fake clock: the test locks the seats by hand and moves the
/// clock and the fake timers together with [advance].
final class CountdownRig {
  CountdownRig._(this.container, this.server, this.backend, this.round, this.done, this.host, this.flow);

  /// The night's flow the stop runs under: pause and resume it to pause the stop the way the host does.
  final NightFlowController flow;

  /// Who sits at the host screen.
  final HostSeat host;

  /// The app's container.
  final ProviderContainer container;

  /// The host server the round runs on (no phone joins it).
  final HostServer server;

  /// The City music's fake engine; the one-shot sounds go to [sounds] of host_harness.dart.
  final FakeCityAudioBackend backend;

  /// The stop's choice round.
  final ChoiceRound round;

  /// Completes when the stop's run ends.
  final Future<void> done;

  /// The fake clock, in ms.
  static int clockMs = _startMs;

  /// The stop's controller.
  StopController get controller => container.read(cityStopProvider)!.controller;

  /// The seats of the round, in order.
  List<String> get seats => round.players;

  /// Locks every seat but [except] in on Save, as a remote phone does.
  void lockAll({Set<String> except = const {}}) {
    for (final id in round.players) {
      if (!except.contains(id)) round.pick(id, pickId: stopSaveId, locked: true);
    }
  }

  /// Locks every seat in: the remote ones as above, the host seat (when there is one) through its shop panel's own
  /// buttons (the Save card, then Lock in), so the hold starts.
  Future<void> lockEveryone(WidgetTester tester) async {
    lockAll(except: {if (host != HostSeat.none) 'p1'});
    await tester.pump();
    if (host != HostSeat.none) {
      final isRail = host == HostSeat.phone;
      // The rail's card is a toggle: a Save already held (taken back by Change) is not tapped again.
      if (!isRail || round.heldPicks['p1']?.cardId != stopSaveId) {
        await tester.tap(find.byKey(Key(isRail ? 'railSave' : 'localShopCard-$stopSaveId')));
        await tester.pump();
      }
      await tester.tap(find.byKey(Key(isRail ? 'railLock' : 'localShopLock')));
      await tester.pump();
    }
    await tester.pump();
  }

  /// Moves the injected clock and the fake timers on by [ms] together, after the round's pending changes arrived (the
  /// controller reads the clock when it hears them, before it moves).
  Future<void> advance(WidgetTester tester, int ms) async {
    await tester.pump();
    clockMs += ms;
    await tester.pump(Duration(milliseconds: ms));
    await tester.pump();
  }

  /// Takes the screen down, which cancels the stop and every timer of it.
  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  }
}

/// Mounts a stop of [players] seats (1 to 8) in the real host screen on a device of [device], in [look]; [host] says
/// which seat, the first, sits at the host screen with the shop panel. The clock starts at [CountdownRig.clockMs]
/// reset to its start. [prepare] sees the night just before the stop opens (to fund a seat, build tiles or place a gate).
/// Teardowns for the server are registered; the caller ends the test with [CountdownRig.unmount].
Future<CountdownRig> mountCountdown(
  WidgetTester tester, {
  Size device = const Size(960, 540),
  HostLook look = HostLook.tv,
  int players = 4,
  HostSeat host = HostSeat.none,
  bool isFunded = false,
  void Function(CityNight night)? prepare,
  List<Override> overrides = const [],
}) async {
  CountdownRig.clockMs = _startMs;
  final server = HostServer(
    hostId: 'host-1',
    hostName: 'Test TV',
    appVersion: 'test',
    listeners: [InProcessListener()],
  );
  await tester.runAsync(server.start);
  addTearDown(() => tester.runAsync(server.dispose));
  final backend = FakeCityAudioBackend();
  ChoiceRound? built;
  final ids = [for (var i = 1; i <= players; i++) 'p$i'];
  await pumpHostLook(
    tester,
    look,
    size: device,
    screen: Builder(builder: (context) => hostFrameBuilder(context, const NightScoreboardScreen())),
    overrides: [
      gamePlayersProvider.overrideWith(TestRoster.new),
      nightScheduleProvider.overrideWithValue((after, fire) => _NoTimer()),
      cityAudioBackendProvider.overrideWithValue(backend),
      cityStopRoundsProvider.overrideWithValue(
        StopRounds(
          nowMs: () => CountdownRig.clockMs,
          roundFor: (present, setup, timing) => built = ChoiceRound(
            server: server,
            players: present,
            localPlayers: host == HostSeat.none ? const {} : const {'p1'},
            setup: setup,
            timing: timing,
          ),
        ),
      ),
      ...overrides,
    ],
  );
  final container = appContainer(tester);
  (container.read(gamePlayersProvider.notifier) as TestRoster).put([
    for (var i = 0; i < players; i++)
      i == 0 && host != HostSeat.none
          ? GamePlayer(
              id: 'p1',
              number: 1,
              nickname: countdownNames[0],
              local: host == HostSeat.tv,
              ownPlayer: host == HostSeat.phone,
            )
          : nightPlayer(ids[i], i + 1, countdownNames[i]),
  ]);
  container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
  container.read(cityNightProvider.notifier).start(const NightSettings(length: NightLength.five, cityRush: true), ids);
  await tester.pumpAndSettle();
  final night = container.read(cityNightProvider)!;
  for (final id in ids) {
    // With [isFunded] every seat can afford a Build, so a test can lock in on a second card.
    while (isFunded && night.bolts(id) < night.rules.tileCost) {
      night.saveBolts(id);
    }
  }
  prepare?.call(night);
  final flow = NightFlowController(rounds: 5);
  addTearDown(flow.dispose);
  final done = container.read(cityStopProvider.notifier).run(1, flow);
  await tester.pump();
  return CountdownRig._(container, server, backend, built!, done, host, flow);
}
