import 'dart:async';

import 'package:connection/connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/stop_cards.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:party_host/src/night/night_flow_controller.dart';
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/ui/city_stop_view.dart';

import '../support/host_harness.dart';
import '../support/night_harness.dart';

final _cityRush = const NightSettings(length: NightLength.five, cityRush: true);

final class _NoTimer implements Timer {
  @override
  void cancel() {}

  @override
  bool get isActive => false;

  @override
  int get tick => 0;
}

/// The host phone's own player is a connected controller (no `local` flag); a TV host's keyboard player is `local`.
GamePlayer _own(String id, int n, {required bool phone}) =>
    GamePlayer(id: id, number: n, nickname: 'MW', local: !phone, ownPlayer: phone);

/// Runs the real default stop rounds (no fake) at the stop after game 1.
Future<void> _pumpStop(
  WidgetTester tester, {
  required Size device,
  required List<GamePlayer> roster,
  required List<String> seats,
}) async {
  final server = HostServer(
    hostId: 'host-1',
    hostName: 'Test TV',
    appVersion: 'test',
    listeners: [InProcessListener()],
  );
  await tester.runAsync(server.start);
  addTearDown(() => tester.runAsync(server.dispose));
  final host = ServerGameHost(server);
  addTearDown(host.dispose);
  await pumpHost(
    tester,
    size: device,
    screen: Builder(builder: (context) => hostFrameBuilder(context, const NightScoreboardScreen())),
    overrides: [
      gameHostProvider.overrideWithValue(host),
      gamePlayersProvider.overrideWith(TestRoster.new),
      nightScheduleProvider.overrideWithValue((after, fire) => _NoTimer()),
    ],
  );
  final container = appContainer(tester);
  (container.read(gamePlayersProvider.notifier) as TestRoster).put(roster);
  container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
  container.read(cityNightProvider.notifier).start(_cityRush, seats);
  await tester.pumpAndSettle();
  final flow = NightFlowController(rounds: 5);
  addTearDown(flow.dispose);
  unawaited(container.read(cityStopProvider.notifier).run(1, flow));
  await tester.pump();
}

void main() {
  const frames = [
    (label: 'phone host 1200x540 at 0.667', device: Size(800, 360), phone: true),
    (label: 'TV host 960x540 at 2.0', device: Size(1920, 1080), phone: false),
  ];
  for (final f in frames) {
    testWidgets('${f.label}: one player sees Your shop with Build/Save and Lock in', (tester) async {
      await _pumpStop(
        tester,
        device: f.device,
        roster: [_own('p1', 1, phone: f.phone)],
        seats: ['p1'],
      );
      expect(find.byType(CityStopView), findsOneWidget);
      expect(find.byKey(const Key('stopLocalPanel')), findsOneWidget);
      expect(find.byKey(const Key('localShopCard-$stopBuildId')), findsOneWidget);
      expect(find.byKey(const Key('localShopCard-$stopSaveId')), findsOneWidget);
      expect(find.byKey(const Key('localShopLock')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('${f.label}: with a second player the shop is still there', (tester) async {
      await _pumpStop(
        tester,
        device: f.device,
        roster: [
          _own('p1', 1, phone: f.phone),
          nightPlayer('p2', 2, 'Sam'),
        ],
        seats: ['p1', 'p2'],
      );
      expect(find.byKey(const Key('stopLocalPanel')), findsOneWidget);
      expect(find.byKey(const Key('localShopLock')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
