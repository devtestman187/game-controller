import 'dart:async';

import 'package:connection/connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/stop_controller.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:party_host/src/night/night_flow_controller.dart';
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:party_host/src/night/night_settings.dart';

import '../support/host_harness.dart';
import '../support/night_harness.dart';

/// The fake clock's start, in ms, and the steps the pause test moves it by.
const _startMs = 1000;
const _seats = ['p1', 'p2'];
const _nightRounds = 5;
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

/// Plays round 1 to its scoreboard and runs the scoreboard's wait: the stop hook runs.
void _toStop(NightFlowController controller) {
  controller
    ..startNow()
    ..roundEnded()
    ..next()
    ..next();
}

void main() {
  group('the host phone\'s own shop', () {
    testWidgets('a tap on a card and on lock in stores a locked pick; unlocked it is not defaulted early', (
      tester,
    ) async {
      final scheduler = _Scheduler();
      final clock = _Clock();
      final server = HostServer(
        hostId: 'host-1',
        hostName: 'Test TV',
        appVersion: 'test',
        listeners: [InProcessListener()],
      );
      await tester.runAsync(server.start);
      addTearDown(() => tester.runAsync(server.dispose));
      ChoiceRound? round;
      await pumpHost(
        tester,
        screen: Builder(builder: (context) => hostFrameBuilder(context, const NightScoreboardScreen())),
        overrides: [
          gamePlayersProvider.overrideWith(TestRoster.new),
          nightScheduleProvider.overrideWithValue(scheduler.schedule),
          cityStopRoundsProvider.overrideWithValue(
            StopRounds(
              nowMs: () => clock.ms,
              roundFor: (present, setup, timing) => round = ChoiceRound(
                server: server,
                players: present,
                localPlayers: const {'p1'},
                setup: setup,
                timing: timing,
              ),
            ),
          ),
        ],
      );
      final container = appContainer(tester);
      (container.read(gamePlayersProvider.notifier) as TestRoster).put([
        const GamePlayer(id: 'p1', number: 1, nickname: 'Mia', local: true),
        nightPlayer('p2', 2, 'Sam'),
      ]);
      container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
      container.read(cityNightProvider.notifier).start(_cityRush, _seats);
      await tester.pumpAndSettle();
      final night = container.read(cityNightProvider)!;
      while (night.bolts('p1') < night.rules.tileCost) {
        night.saveBolts('p1');
      }
      final boltsBefore = night.bolts('p1');
      final flow = NightFlowController(rounds: _nightRounds);
      addTearDown(flow.dispose);
      final done = container.read(cityStopProvider.notifier).run(1, flow);
      await tester.pump();
      expect(find.byKey(const Key('mapShopRail')), findsOneWidget);
      expect(find.byKey(const Key('railBolts')), findsOneWidget, reason: 'the balance is shown');
      // The road strip and its "Up to here" chip moved to the map: the road-strip assertions (cells, studs, token,
      // Free, Up to here) live in local_road_strip_test.dart.

      await tester.tap(find.byKey(const Key('railBuild')));
      await tester.pump();
      expect(round!.lockedIds, isEmpty, reason: 'a tap on a card alone does not lock in');

      await tester.pump(stopGrace - const Duration(seconds: 1));
      expect(
        round!.lockedIds,
        isEmpty,
        reason: 'the away phone holds its seat until the deadline, so nothing is locked',
      );
      expect(round!.isClosed, isFalse);

      await tester.tap(find.byKey(const Key('railLock')));
      await tester.pump();
      expect(round!.lockedIds, {'p1'}, reason: 'the local player is locked in, the away phone still held');

      await tester.pump(const Duration(seconds: 2));
      expect(
        round!.isClosed,
        isTrue,
        reason: 'the stop closes at its deadline, which is when the away phone is defaulted',
      );

      round!.close();
      await tester.pump();
      await tester.pump();
      // The seat list's "Build 1 (3 Bolts)" row is gone with the old layout (map-home B9): the reveal says that the local
      // player built one tile, and the Bolts it cost leave the purse (the map's own reveal is maphome_tv_test's MH9).
      final reveal = container.read(cityStopProvider)!.reveal!.singleWhere((r) => r.playerId == 'p1');
      expect(reveal.builds, 1, reason: 'the Build the rail stored is the one the stop built');
      expect(find.byKey(const Key('mapShopRail')), findsNothing, reason: 'no rail once the round is closed');
      scheduler.fires.last();
      await done;
      await tester.pumpAndSettle();
      expect(night.bolts('p1'), boltsBefore - night.rules.tileCost, reason: 'the Build is paid at the shop\'s price');
      expect(tester.takeException(), isNull);
    });

    testWidgets('with only the Plaza left to build, a short Build reads Need Bolts, not Road is finished', (
      tester,
    ) async {
      final scheduler = _Scheduler();
      final server = HostServer(
        hostId: 'host-1',
        hostName: 'Test TV',
        appVersion: 'test',
        listeners: [InProcessListener()],
      );
      await tester.runAsync(server.start);
      addTearDown(() => tester.runAsync(server.dispose));
      ChoiceRound? round;
      await pumpHost(
        tester,
        screen: Builder(builder: (context) => hostFrameBuilder(context, const NightScoreboardScreen())),
        overrides: [
          gamePlayersProvider.overrideWith(TestRoster.new),
          nightScheduleProvider.overrideWithValue(scheduler.schedule),
          cityStopRoundsProvider.overrideWithValue(
            StopRounds(
              nowMs: () => _startMs,
              roundFor: (present, setup, timing) => round = ChoiceRound(
                server: server,
                players: present,
                localPlayers: const {'p1'},
                setup: setup,
                timing: timing,
              ),
            ),
          ),
        ],
      );
      final container = appContainer(tester);
      (container.read(gamePlayersProvider.notifier) as TestRoster).put([
        const GamePlayer(id: 'p1', number: 1, nickname: 'Mia', local: true),
        nightPlayer('p2', 2, 'Sam'),
      ]);
      container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
      container.read(cityNightProvider.notifier).start(_cityRush, _seats);
      await tester.pumpAndSettle();
      final night = container.read(cityNightProvider)!;
      final tileCost = night.rules.tileCost;
      // All but the Plaza: a road of roadLength tiles, the Plaza included, less one tile is built here.
      final builtTiles = night.rules.roadLength - 1;
      while (night.bolts('p1') < builtTiles * tileCost) {
        night.saveBolts('p1');
      }
      night
        ..build('p1', night.rules.buildCap)
        ..build('p1', builtTiles - night.rules.buildCap);
      expect(night.tilesLeft('p1'), 1, reason: 'the Plaza is the one tile left to build');
      expect(night.bolts('p1'), lessThan(tileCost), reason: 'Bolts are short of a Build');

      final flow = NightFlowController(rounds: _nightRounds);
      addTearDown(flow.dispose);
      final done = container.read(cityStopProvider.notifier).run(1, flow);
      await tester.pump();
      expect(find.byKey(const Key('mapShopRail')), findsOneWidget);
      expect(
        find.descendant(of: find.byKey(const Key('railBuild')), matching: find.textContaining('Need $tileCost')),
        findsOneWidget,
        reason: 'the Build says why',
      );
      expect(find.text(ShopText.roadFinished), findsNothing, reason: 'the Plaza is still a tile to build');

      round!.close();
      await tester.pump();
      await tester.pump();
      scheduler.fires.last();
      await done;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('the scoreboard screen footer', () {
    testWidgets('hides the footer and the score rows during a stop and brings them back after it', (tester) async {
      final scheduler = _Scheduler();
      final clock = _Clock();
      final server = HostServer(
        hostId: 'host-1',
        hostName: 'Test TV',
        appVersion: 'test',
        listeners: [InProcessListener()],
      );
      await tester.runAsync(server.start);
      addTearDown(() => tester.runAsync(server.dispose));
      ChoiceRound? round;
      await pumpHost(
        tester,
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
      // The host phone's map home (map-home B8) shows a rank chip per player between games, the stop's map during one (no
      // points rows); a TV look shows the map home's lines instead (maphome_tv_test).
      final lines = find.byKey(const Key('hostHomeChip-p1'));
      expect(lines, findsOneWidget);
      expect(find.byKey(const Key('stopMap')), findsNothing);
      // The way on waits for the stop (map-home B5): a game started now would skip it. The host's two game buttons are
      // part of the way on, so they come with the how-to card after the stop (checked at the end).
      expect(find.byKey(const Key('nightShapeRace')), findsNothing);

      final flow = container.read(nightFlowControllerProvider)!;
      _toStop(flow);
      await tester.pump();
      expect(find.byKey(const Key('stopMap')), findsOneWidget);
      expect(find.byType(ScoreRow), findsNothing);
      expect(find.byKey(const Key('nightShapeRace')), findsNothing);
      expect(find.byKey(const Key('nightBumper')), findsNothing);
      expect(find.byKey(const Key('nightBackToGames')), findsNothing);

      round!.close();
      await tester.pump();
      await tester.pump();
      scheduler.fires.last();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('stopMap')), findsNothing);
      expect(lines, findsOneWidget);
      expect(find.byKey(const Key('nightShapeRace')), findsOneWidget);
    });
  });
}
