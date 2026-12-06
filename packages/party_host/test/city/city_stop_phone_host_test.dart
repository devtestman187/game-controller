import 'dart:async';

import 'package:connection/connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:party_host/src/night/night_flow_controller.dart';
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:party_host/src/night/night_settings.dart';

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
  bool isTvLook = false,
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
      if (isTvLook) toyTvProvider.overrideWithValue(true),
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
  testWidgets('TV look: a tap on Save and on Lock in on the rail locks the seat in, and Undo takes the lock back', (
    tester,
  ) async {
    await _pumpStop(
      tester,
      device: const Size(1920, 1080),
      roster: [_own('p1', 1, phone: false), nightPlayer('p2', 2, 'Sam')],
      seats: ['p1', 'p2'],
      isTvLook: true,
    );
    final round = appContainer(tester).read(cityStopProvider)!.controller.round!;
    await tester.tap(find.byKey(const Key('railSave')));
    await tester.pump();
    expect(round.lockedIds, isEmpty, reason: 'a tap on a card alone does not lock in');
    await tester.tap(find.byKey(const Key('railLock')));
    await tester.pump();
    expect(round.lockedIds, {'p1'}, reason: 'Lock in stores the pick through the same callbacks as the host phone');
    expect(find.byKey(const Key('railUndo')), findsOneWidget);
    await tester.tap(find.byKey(const Key('railUndo')));
    await tester.pump();
    expect(round.lockedIds, isEmpty, reason: 'Undo takes the lock back');
    expect(tester.takeException(), isNull);
  });

  const frames = [
    (label: 'phone host 1200x540 at 0.667', device: Size(800, 360), phone: true),
    (label: 'TV host 960x540 at 2.0', device: Size(1920, 1080), phone: false),
  ];
  // The same two frames with the host phone's own screen (menu look: the full-screen map shop) and with the TV look (the
  // map stage with the shared rail beside it, map-home B9).
  for (final f in frames) {
    for (final isTv in [false, true]) {
      final label = '${f.label}${isTv ? ' with the TV look' : ''}';
      testWidgets('$label: one player sees the rail with Build/Save and Lock in', (tester) async {
        await _pumpStop(
          tester,
          device: f.device,
          roster: [_own('p1', 1, phone: f.phone)],
          seats: ['p1'],
          isTvLook: isTv,
        );
        expect(find.byKey(const Key('mapShopRail')), findsOneWidget, reason: 'the host screen shows the shared rail');
        expect(find.byKey(const Key('railBuild')), findsOneWidget);
        expect(find.byKey(const Key('railSave')), findsOneWidget);
        expect(find.byKey(const Key('railLock')), findsOneWidget);
        // The TV look keeps the stage's own timer and has no menu behind the dots; the menu look has the dots and no stage.
        expect(find.byKey(const Key('stopTimer')), isTv ? findsOneWidget : findsNothing);
        expect(find.byKey(const Key('railDots')), isTv ? findsNothing : findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('$label: with a second player the shop is still there', (tester) async {
        await _pumpStop(
          tester,
          device: f.device,
          roster: [
            _own('p1', 1, phone: f.phone),
            nightPlayer('p2', 2, 'Sam'),
          ],
          seats: ['p1', 'p2'],
          isTvLook: isTv,
        );
        expect(find.byKey(const Key('mapShopRail')), findsOneWidget);
        expect(find.byKey(const Key('railLock')), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
