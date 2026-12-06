import 'dart:async';

import 'package:connection/connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_plan.dart';
import 'package:party_host/src/city/city_snapshot.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:party_host/src/night/night_flow_controller.dart';
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:party_host/src/night/night_settings.dart';

import '../support/host_harness.dart';
import '../support/night_harness.dart';

/// The planned tiles of a player who sits at a TV-look host screen (map-home B9, B10): the shop rail's Build pick is drawn on
/// the stage's map as the tiles it would build, with the "Up to here" chip, as the joined phone's map shop draws them. The
/// old road strip drew them for this seat before the stop moved onto the map stage.

final _cityRush = const NightSettings(length: NightLength.five, cityRush: true);

final class _NoTimer implements Timer {
  @override
  void cancel() {}

  @override
  bool get isActive => false;

  @override
  int get tick => 0;
}

/// The stop after game 1 on a 1920x1080 TV look: [Mia] sits at the screen (a local seat), [Sam] is on a phone.
Future<ProviderContainer> _pumpTvStop(WidgetTester tester) async {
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
    size: const Size(1920, 1080),
    screen: Builder(builder: (context) => hostFrameBuilder(context, const NightScoreboardScreen())),
    overrides: [
      toyTvProvider.overrideWithValue(true),
      gameHostProvider.overrideWithValue(host),
      gamePlayersProvider.overrideWith(TestRoster.new),
      nightScheduleProvider.overrideWithValue((after, fire) => _NoTimer()),
    ],
  );
  final container = appContainer(tester);
  (container.read(gamePlayersProvider.notifier) as TestRoster).put([
    const GamePlayer(id: 'p1', number: 1, nickname: 'Mia', local: true),
    nightPlayer('p2', 2, 'Sam'),
  ]);
  container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
  container.read(cityNightProvider.notifier).start(_cityRush, ['p1', 'p2']);
  await tester.pumpAndSettle();
  final night = container.read(cityNightProvider)!;
  while (night.bolts('p1') < night.rules.tileCost * 3) {
    night.saveBolts('p1');
  }
  final flow = NightFlowController(rounds: 5);
  addTearDown(flow.dispose);
  unawaited(container.read(cityStopProvider.notifier).run(1, flow));
  await tester.pump();
  return container;
}

CityPlan? _planOnMap(WidgetTester tester) => tester.widget<CityMapView>(find.byType(CityMapView)).plan;

void main() {
  testWidgets('a local seat\'s Build pick is drawn on the stage map as planned tiles with "Up to here"', (
    tester,
  ) async {
    final container = await _pumpTvStop(tester);
    final night = container.read(cityNightProvider)!;
    expect(find.byKey(const Key('mapShopRail')), findsOneWidget, reason: 'the seat has the shared rail');
    expect(_planOnMap(tester), isNull, reason: 'nothing is planned before a pick');

    await tester.tap(find.byKey(const Key('railBuild')));
    await tester.pump();
    var plan = _planOnMap(tester);
    expect(plan, isNotNull, reason: 'Build plans tiles on the map');
    expect(plan!.label, ShopText.roadUpToHere, reason: 'the chip says where the build ends');
    expect(plan.count, 1);
    expect(plan.first, night.tilesBuilt('p1'), reason: 'the plan starts at the first unbuilt tile of the seat\'s road');
    expect(plan.roadId, citySnapshot(night).tokens.firstWhere((t) => t.playerId == 'p1').roadId);

    await tester.tap(find.byKey(const Key('railBuild')));
    await tester.pump();
    plan = _planOnMap(tester);
    expect(plan!.count, 2, reason: 'the plan follows the Build count');

    await tester.tap(find.byKey(const Key('railLock')));
    await tester.pump();
    expect(_planOnMap(tester)?.count, 2, reason: 'the plan stays once the pick is locked in');

    await tester.tap(find.byKey(const Key('railUndo')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('railSave')));
    await tester.pump();
    expect(_planOnMap(tester), isNull, reason: 'Save lays no tile: no plan');
    expect(tester.takeException(), isNull);
  });

  testWidgets('a new stop starts with no plan', (tester) async {
    final container = await _pumpTvStop(tester);
    await tester.tap(find.byKey(const Key('railBuild')));
    await tester.pump();
    expect(_planOnMap(tester), isNotNull);
    final round = container.read(cityStopProvider)!.controller.round!;
    round.close();
    await tester.pump();
    await tester.pump();
    expect(_planOnMap(tester), isNull, reason: 'the closed round has no rail and no plan');
  });
}
