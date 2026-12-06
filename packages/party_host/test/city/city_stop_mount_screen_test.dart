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

/// The seats of the night: two phones.
const _seats = ['p1', 'p2'];

/// The rounds a night lasts in the tests.
const _nightRounds = 5;

final _cityRush = const NightSettings(length: NightLength.five, cityRush: true);

final class _Clock {
  int ms = 1000;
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

void main() {
  group('the scoreboard screen', () {
    const frames = [
      (label: '960x540 at 2.0', device: Size(1920, 1080)),
      (label: '960x600 at 1.33', device: Size(1280, 800)),
    ];
    for (final frame in frames) {
      testWidgets('shows the stop on the map home while a stop runs and the map home otherwise, ${frame.label}', (
        tester,
      ) async {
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
        expect(find.byKey(const Key('stopMap')), findsNothing, reason: 'the home map is not the stop');
        expect(find.byKey(const Key('nightBackToGames')), findsNothing);

        final flow = NightFlowController(rounds: _nightRounds);
        addTearDown(flow.dispose);
        final done = container.read(cityStopProvider.notifier).run(1, flow);
        await tester.pump();
        expect(find.byKey(const Key('stopMap')), findsOneWidget, reason: 'the stop stands on the map home');
        expect(tester.takeException(), isNull);

        round!.close();
        await tester.pump();
        await tester.pump();
        expect(find.byKey(const Key('stopMap')), findsOneWidget);
        scheduler.fires.last();
        await done;
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('stopMap')), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
