import 'dart:async';

import 'package:connection/connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/city_night_save.dart';
import 'package:party_host/src/city/night_adapter.dart';
import 'package:party_host/src/city/stop_cards.dart';
import 'package:party_host/src/city/stop_controller.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:party_host/src/night/night_flow.dart';
import 'package:party_host/src/night/night_flow_controller.dart';
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/ui/city_stop_view.dart';
import 'package:protocol/protocol.dart';

import '../support/fake_prefs.dart';
import '../support/host_harness.dart';
import '../support/night_harness.dart';

/// The fake clock's start, in ms, and the steps the pause test moves it by.
const _startMs = 1000;
const _beforePauseMs = 5000;
const _pausedForMs = 10000;
const _afterResumeMs = 2000;

/// The seats of the night: two phones.
const _seats = ['p1', 'p2'];

/// The rounds a night lasts in the tests.
const _nightRounds = 5;

/// What the reveal hold is on the night's schedule, in seconds.
const _revealHoldS = 3;

final _cityRush = const NightSettings(length: NightLength.five, cityRush: true);

final class _Clock {
  int ms = _startMs;
}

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

final class _FixedSettings extends NightSettingsNotifier {
  _FixedSettings(this._settings);

  final NightSettings _settings;

  @override
  NightSettings build() => _settings;
}

/// A night container with a fake clock, a fake scheduler and a stop whose round runs on a real in-process server
/// with no phones: the test picks and closes the round by hand.
final class _Rig {
  _Rig(this.container, this.server, this.clock, this.scheduler, this.prefs);

  final ProviderContainer container;
  final HostServer server;
  final _Clock clock;
  final _Scheduler scheduler;
  final FakePrefs prefs;
  ChoiceRound? round;
  int roundsBuilt = 0;

  CityStopNotifier get stop => container.read(cityStopProvider.notifier);

  /// Gives [id] enough saves to afford one build.
  void fund(String id) {
    final night = container.read(cityNightProvider)!;
    while (night.bolts(id) < night.rules.tileCost) {
      night.saveBolts(id);
    }
  }
}

Future<_Rig> _rig({
  NightSettings settings = const NightSettings(length: NightLength.five, cityRush: true),
  FakePrefs? savedPrefs,
  bool resume = false,
}) async {
  final link = InProcessListener();
  final server = HostServer(hostId: 'host-1', hostName: 'Test TV', appVersion: 'test', listeners: [link]);
  await server.start();
  addTearDown(server.dispose);
  final clock = _Clock();
  final scheduler = _Scheduler();
  final prefs = savedPrefs ?? FakePrefs();
  late final _Rig rig;
  final rounds = StopRounds(
    nowMs: () => clock.ms,
    roundFor: (present, setup, timing) {
      rig.roundsBuilt++;
      return rig.round = ChoiceRound(server: server, players: present, setup: setup, timing: timing);
    },
  );
  final container = ProviderContainer(
    overrides: [
      prefsProvider.overrideWithValue(prefs),
      gamePlayersProvider.overrideWith(TestRoster.new),
      nightSettingsProvider.overrideWith(() => _FixedSettings(settings)),
      nightScheduleProvider.overrideWithValue(scheduler.schedule),
      cityStopRoundsProvider.overrideWithValue(rounds),
    ],
  );
  addTearDown(container.dispose);
  (container.read(gamePlayersProvider.notifier) as TestRoster).put([
    nightPlayer('p1', 1, 'Mia'),
    nightPlayer('p2', 2, 'Sam'),
  ]);
  if (!resume) container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
  rig = _Rig(container, server, clock, scheduler, prefs);
  return rig;
}

/// Plays round 1 to its scoreboard and runs the scoreboard's wait: the stop hook runs.
void _toStop(NightFlowController controller) {
  controller
    ..startNow()
    ..roundEnded()
    ..next()
    ..next();
}

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  test('a stop after a scoreboard builds the picks, saves the night, shows the reveal and goes idle', () async {
    final rig = await _rig();
    rig.fund('p1');
    final night = rig.container.read(cityNightProvider)!;
    final tilesBefore = night.tilesBuilt('p1');
    final controller = rig.container.read(nightFlowControllerProvider)!;
    expect(controller.stopHook, isNotNull);

    _toStop(controller);
    await _settle();
    final active = rig.container.read(cityStopProvider)!;
    expect(active.controller.seatIds, _seats);
    expect(active.reveal, isNull);
    expect(controller.isStopActive, isTrue);

    rig.round!.pick('p1', pickId: stopBuildId, locked: true);
    await _settle();
    expect(rig.container.read(cityStopProvider)!.controller.lockedIds, {'p1'});
    rig.round!.close();
    await _settle();

    final shown = rig.container.read(cityStopProvider)!;
    expect(shown.reveal!.map((r) => (r.playerId, r.builds, r.saved)), [('p1', 1, false), ('p2', 0, true)]);
    expect(night.tilesBuilt('p1'), tilesBefore + 1);
    expect(CityNightSave(rig.prefs).load(decider: NightChampionDecider())!.tilesBuilt('p1'), tilesBefore + 1);
    expect(rig.scheduler.asked.last, const Duration(seconds: _revealHoldS));
    expect(controller.isStopActive, isTrue);

    rig.scheduler.fires.last();
    await _settle();
    expect(rig.container.read(cityStopProvider), isNull);
    expect(controller.isStopActive, isFalse);
  });

  test('a Quick night has no City night, so the stop returns at once and builds no round', () async {
    final rig = await _rig(settings: const NightSettings());
    final controller = rig.container.read(nightFlowControllerProvider)!;
    expect(rig.container.read(cityNightProvider), isNull);
    expect(controller.stopHook, isNull);

    await rig.stop.run(1, controller);

    expect(rig.container.read(cityStopProvider), isNull);
    expect(rig.roundsBuilt, 0);
  });

  test('a night whose seats are all away runs no stop', () async {
    final rig = await _rig();
    final night = rig.container.read(cityNightProvider)!;
    for (final id in _seats) {
      night.setAbsent(id, true);
    }
    final controller = rig.container.read(nightFlowControllerProvider)!;

    await rig.stop.run(1, controller);

    expect(rig.container.read(cityStopProvider), isNull);
    expect(rig.roundsBuilt, 0);
  });

  test('a night pause during the stop holds secondsLeft and the resume continues it', () async {
    final rig = await _rig();
    final controller = rig.container.read(nightFlowControllerProvider)!;
    _toStop(controller);
    await _settle();
    final stop = rig.container.read(cityStopProvider)!.controller;
    expect(stop.secondsLeft, stopDuration.inSeconds);

    rig.clock.ms += _beforePauseMs;
    expect(controller.pause(), isTrue);
    expect(rig.round!.isPaused, isTrue);
    final held = stop.secondsLeft;
    rig.clock.ms += _pausedForMs;
    expect(stop.secondsLeft, held);

    expect(controller.resume(), isTrue);
    expect(rig.round!.isPaused, isFalse);
    rig.clock.ms += _afterResumeMs;
    final expectedLeft = stopDuration.inSeconds - (_beforePauseMs + _afterResumeMs) ~/ 1000;
    expect(stop.secondsLeft, expectedLeft);
  });

  test('ending the party night during a stop cancels it: run completes, idle, nothing saved or built again', () async {
    final rig = await _rig();
    final controller = rig.container.read(nightFlowControllerProvider)!;
    var isRoundClosed = false;
    final done = rig.stop.run(1, controller);
    await _settle();
    expect(rig.container.read(cityStopProvider), isNotNull);
    unawaited(rig.round!.changes.drain<void>().then((_) => isRoundClosed = true));

    rig.container.read(partyNightProvider.notifier).end();
    await done;
    await _settle();

    expect(rig.container.read(cityStopProvider), isNull);
    expect(rig.container.read(cityNightProvider), isNull);
    expect(CityNightSave(rig.prefs).load(decider: NightChampionDecider()), isNull);
    expect(isRoundClosed, isTrue);
    expect(rig.scheduler.asked, isEmpty);
    expect(rig.roundsBuilt, 1);
  });

  test('disposing the container during a stop cancels the controller and run completes', () async {
    final rig = await _rig();
    final controller = rig.container.read(nightFlowControllerProvider)!;
    final done = rig.stop.run(1, controller);
    await _settle();
    var isRoundClosed = false;
    unawaited(rig.round!.changes.drain<void>().then((_) => isRoundClosed = true));

    rig.container.dispose();
    await done;
    await _settle();

    expect(isRoundClosed, isTrue);
  });

  group('the default stop rounds', () {
    ProviderContainer rounds({required GameHost host, required List<GamePlayer> players}) {
      final container = ProviderContainer(
        overrides: [gameHostProvider.overrideWithValue(host), gamePlayersProvider.overrideWith(TestRoster.new)],
      );
      addTearDown(container.dispose);
      (container.read(gamePlayersProvider.notifier) as TestRoster).put(players);
      return container;
    }

    test('a host that is not a server host gives no rounds', () {
      final container = rounds(host: MemoryGameHost(), players: [nightPlayer('p1', 1)]);
      expect(container.read(cityStopRoundsProvider), isNull);
    });

    Future<ServerGameHost> serverHost() async {
      final server = HostServer(
        hostId: 'host-1',
        hostName: 'Test TV',
        appVersion: 'test',
        listeners: [InProcessListener()],
      );
      await server.start();
      addTearDown(server.dispose);
      final host = ServerGameHost(server);
      addTearDown(host.dispose);
      return host;
    }

    ChoiceRound buildRound(StopRounds rounds, List<String> ids) => rounds.roundFor(
      ids,
      ChoiceRoundSetup(
        round: 1,
        title: 'Stop',
        cardsFor: (_) => const [ChoiceCard(id: 'save', title: 'Save')],
      ),
      ChoiceTiming(duration: stopDuration, grace: stopGrace, nowMs: () => _startMs),
    );

    test('a roster of only simulated players gives no rounds', () async {
      final container = rounds(
        host: await serverHost(),
        players: [const GamePlayer(id: 's1', number: 2, simulated: true)],
      );
      expect(container.read(cityStopRoundsProvider), isNull);
    });

    test('a host with only the local player runs the stop: its round seats the local player as local', () async {
      final container = rounds(
        host: await serverHost(),
        players: [const GamePlayer(id: 'l1', number: 1, local: true)],
      );
      final stopRounds = container.read(cityStopRoundsProvider);
      expect(stopRounds, isNotNull);
      final round = buildRound(stopRounds!, ['l1']);
      addTearDown(round.dispose);
      expect(round.players, ['l1']);
      expect(round.localPlayers, {'l1'});
      expect(stopRounds.listsChoices('l1'), isTrue);
    });

    test('a simulated player is no seat of the round, a phone is and is not local', () async {
      final container = rounds(
        host: await serverHost(),
        players: [
          const GamePlayer(id: 'l1', number: 1, local: true),
          const GamePlayer(id: 's1', number: 2, simulated: true),
          nightPlayer('p1', 3),
        ],
      );
      final round = buildRound(container.read(cityStopRoundsProvider)!, ['l1', 's1', 'p1']);
      addTearDown(round.dispose);
      expect(round.players, ['l1', 'p1']);
      expect(round.localPlayers, {'l1'});
    });

    test('listsChoices: true for the local player and a capable phone, false for an old phone', () async {
      final link = InProcessListener();
      final server = HostServer(
        hostId: 'host-1',
        hostName: 'Test TV',
        appVersion: 'test',
        listeners: [link],
        capabilities: const [Capability.choices],
      );
      await server.start();
      addTearDown(server.dispose);
      final host = ServerGameHost(server);
      addTearDown(host.dispose);
      for (final (id, caps) in [
        ('new1', const [Capability.choices]),
        ('old1', const <String>[]),
      ]) {
        final client = ControllerClient(
          identity: ControllerIdentity(
            controllerId: id,
            name: id,
            platform: 'android',
            appVersion: 'test',
            capabilities: caps,
          ),
          connector: InProcessConnector(link),
          retryDelays: const [Duration(minutes: 5)],
        );
        addTearDown(client.dispose);
        client.connect(
          HostAddress.local(hostId: server.hostId, name: 'Test TV'),
          code: server.pairingCode,
        );
        await client.changes.firstWhere((s) => s.isConnected).timeout(const Duration(seconds: 5));
      }
      final container = rounds(
        host: host,
        players: [
          const GamePlayer(id: 'l1', number: 1, local: true),
          nightPlayer('new1', 2),
          nightPlayer('old1', 3),
        ],
      );
      final stopRounds = container.read(cityStopRoundsProvider)!;

      expect(stopRounds.listsChoices('l1'), isTrue, reason: 'the local player');
      expect(stopRounds.listsChoices('new1'), isTrue, reason: 'a phone with the choices capability');
      expect(stopRounds.listsChoices('old1'), isFalse, reason: 'an old phone: no Roadworks');
      expect(stopRounds.listsChoices('nobody'), isFalse, reason: 'an unknown id');
    });
  });

  group('the scoreboard screen', () {
    const frames = [
      (label: '960x540 at 2.0', device: Size(1920, 1080)),
      (label: '960x600 at 1.33', device: Size(1280, 800)),
    ];
    for (final frame in frames) {
      testWidgets('shows CityStopView while a stop runs and the scoreboard otherwise, ${frame.label}', (tester) async {
        final scheduler = _Scheduler();
        final clock = _Clock();
        final link = InProcessListener();
        final server = HostServer(hostId: 'host-1', hostName: 'Test TV', appVersion: 'test', listeners: [link]);
        await tester.runAsync(server.start);
        addTearDown(() => tester.runAsync(server.dispose));
        ChoiceRound? round;
        await pumpHost(
          tester,
          size: frame.device,
          screen: Builder(builder: (context) => hostFrameBuilder(context, const NightScoreboardScreen())),
          overrides: [
            nightScheduleProvider.overrideWithValue(scheduler.schedule),
            cityStopRoundsProvider.overrideWithValue(
              StopRounds(
                nowMs: () => clock.ms,
                roundFor: (present, setup, timing) =>
                    round = ChoiceRound(server: server, players: present, setup: setup, timing: timing),
              ),
            ),
          ],
        );
        final container = appContainer(tester);
        container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
        container.read(cityNightProvider.notifier).start(_cityRush, _seats);
        await tester.pumpAndSettle();
        expect(find.byType(CityStopView), findsNothing);
        expect(find.byKey(const Key('nightBackToGames')), findsNothing);

        final flow = NightFlowController(rounds: _nightRounds);
        addTearDown(flow.dispose);
        final done = container.read(cityStopProvider.notifier).run(1, flow);
        await tester.pump();
        expect(find.byType(CityStopView), findsOneWidget);
        expect(tester.takeException(), isNull);

        round!.close();
        await tester.pump();
        await tester.pump();
        expect(find.byType(CityStopView), findsOneWidget);
        scheduler.fires.last();
        await done;
        await tester.pumpAndSettle();
        expect(find.byType(CityStopView), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('a restart after a committed stop does not run that stop again', () {
    /// Plays game 1 (p1 last), runs its stop until [pick] is applied and the reveal is shown, then restarts the app
    /// inside the reveal hold: a new container on the same saved prefs. Returns the rig before and after.
    Future<(_Rig, _Rig)> restartInHold(String pick) async {
      final before = await _rig();
      final flow = before.container.read(nightFlowControllerProvider)!;
      before.container
          .read(partyNightProvider.notifier)
          .recordRound(
            roundResult(
              points: const {},
              stats: {
                'p1': {'place': 2},
                'p2': {'place': 1},
              },
            ),
          );
      before.fund('p1');
      _toStop(flow);
      await _settle();
      before.round!.pick('p1', pickId: pick, locked: true);
      await _settle();
      before.round!.close();
      await _settle();
      expect(before.container.read(cityStopProvider)!.reveal, isNotNull);
      final after = await _rig(savedPrefs: before.prefs, resume: true);
      return (before, after);
    }

    test('the stop is not run again, the builds and Bolts count once and the next game starts', () async {
      final (before, after) = await restartInHold(stopBuildId);
      final built = before.container.read(cityNightProvider)!.tilesBuilt('p1');
      final bolts = before.container.read(cityNightProvider)!.bolts('p1');
      expect(built, greaterThan(0));

      final night = after.container.read(cityNightProvider)!;
      expect(night.stopCommitted(1), isTrue);
      final controller = after.container.read(nightFlowControllerProvider)!;
      expect(controller.flow.stage, NightStage.scoreboard);
      after.scheduler.fires.last();
      await _settle();

      expect(after.roundsBuilt, 0);
      expect(after.container.read(cityStopProvider), isNull);
      expect(night.tilesBuilt('p1'), built);
      expect(night.bolts('p1'), bolts);
      expect(controller.isStopActive, isFalse);
      expect((controller.flow.stage, controller.flow.round), (NightStage.howTo, 2));
    });

    test('a used Roadworks offer does not come back', () async {
      final (before, after) = await restartInHold(stopRoadworksId);
      final built = before.container.read(cityNightProvider)!.tilesBuilt('p1');
      expect(before.container.read(cityStopProvider)!.reveal!.any((r) => r.roadCrew), isTrue);

      final night = after.container.read(cityNightProvider)!;
      expect(night.tilesBuilt('p1'), built);
      final controller = after.container.read(nightFlowControllerProvider)!;
      after.scheduler.fires.last();
      await _settle();

      expect(after.roundsBuilt, 0);
      expect(night.tilesBuilt('p1'), built);
      expect(controller.flow.stage, NightStage.howTo);
    });

    test('a committed stop of the last game goes on to the ceremony', () async {
      final rig = await _rig();
      rig.container.read(cityNightProvider)!.markStopDone(_nightRounds);
      final flow = NightFlowController(rounds: _nightRounds);
      addTearDown(flow.dispose);
      flow.stopHook = (round, _) => round == _nightRounds ? rig.stop.run(round, flow) : Future<void>.value();
      for (var round = 1; round <= _nightRounds; round++) {
        _toStop(flow);
        await _settle();
      }

      expect(rig.roundsBuilt, 0);
      expect(flow.isStopActive, isFalse);
      expect(flow.flow.stage, NightStage.ceremony);
    });
  });
}
