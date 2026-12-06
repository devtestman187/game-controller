import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/gate_round.dart' show gateRivals;
import 'package:party_host/src/night/city_stop_provider.dart';

import 'city_rig.dart';
import 'systest_support.dart';

/// Whether the cases are skipped: the host phone's rail comes with A4. Taken off in A4, which makes them run.
const _skip = true; // until A4

Finder _k(String key) => find.byKey(Key(key));

/// map-home Part A, MH1 (docs/test/system-test-plan.md): the host phone's stop shows the shared map-shop rail the joined
/// phones draw (map_shop_rail, moved to party_host in A2) in place of the old local shop panel. The cases drive the
/// phone-host rig (a local player and WebSocket phones, the scoreboard screen mounted) and find the rail by its keys, so
/// they compile today and fail until A4 (host_map_shop.dart) mounts it. MH2 (host menu) and MH3 (tap for info on the
/// joined phone) are widget tests in controller_app; MH3's host-phone half is in maphome_tap_test.dart; MH4 is in
/// maphome_standing_test.dart.
void main() {
  for (final remotes in [3, 7]) {
    systestWidgets(
      'MH1: Build 2 plus Lock in on the host phone rail reaches the stop and pays as today, at ${remotes + 1} players',
      skip: _skip,
      (tester) async {
        final rig = await CityRig.open(tester, remotePhones: remotes, mount: true);
        final local = rig.localId!;
        final night = rig.night;
        final price = night.rules.tileCost;
        while (night.bolts(local) < 2 * price) {
          night.saveBolts(local);
        }
        await rig.play(rig.solo({for (final (i, id) in rig.seats.indexed) id: rig.seats.length - i}));
        await tester.pump();
        final bolts = night.bolts(local);
        final built = night.tilesBuilt(local);
        final stopRound = rig.container.read(cityStopProvider)!.controller.round!;

        expect(_k('mapShopRail'), findsOneWidget, reason: 'the shared rail is the host phone\'s shop');
        expect(_k('stopLocalPanel'), findsNothing, reason: 'the old local shop panel is gone');
        expect(_k('railBolts'), findsOneWidget);
        await tester.tap(_k('railBuild'));
        await tester.pump();
        await tester.tap(_k('railBuild'));
        await tester.pump();
        expect(find.descendant(of: _k('railBuild'), matching: find.text('Build 2')), findsOneWidget);
        await tester.tap(_k('railLock'));
        await tester.pump();
        expect(stopRound.lockedIds, contains(local), reason: 'Lock in reaches the stop');

        for (final id in rig.seats.where((id) => id != local)) {
          await rig.pickCard(id, 1, stopSaveId);
        }
        await rig.t.until(() => stopRound.lockedIds.length == rig.seats.length);
        stopRound.close();
        await rig.t.until(() => rig.container.read(cityStopProvider)?.reveal != null);
        rig.scheduler.fires.last();
        await rig.t.until(() => rig.container.read(cityStopProvider) == null);

        expect(night.tilesBuilt(local), built + 2, reason: 'two tiles were built');
        expect(night.bolts(local), bolts - 2 * price, reason: 'and paid');
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }

  systestWidgets('MH1: the gate pick round shows the rival cards in the rail and no Bolts row', skip: _skip, (
    tester,
  ) async {
    final rig = await CityRig.open(tester, remotePhones: 3, mount: true);
    final local = rig.localId!;
    final night = rig.night;
    final others = rig.seats.where((id) => id != local).toList();
    for (var game = 1; game < night.rules.gateGame; game++) {
      await rig.play(rig.solo({for (final (i, id) in others.indexed) id: others.length - i, local: 0}));
      await tester.pump();
      await rig.finishStop(game);
    }
    await rig.play(rig.solo({local: 9, for (final id in others) id: 1}));
    await tester.pump();
    final controller = rig.container.read(cityStopProvider)!.controller;
    final pick = controller.round!;
    expect(pick.players, [local], reason: 'only the gate winner is asked');
    final rival = gateRivals(night, local).first;

    expect(_k('mapShopRail'), findsOneWidget, reason: 'the gate pick is in the shared rail');
    expect(_k('railBolts'), findsNothing, reason: 'the gate pick has no Bolts row');
    expect(_k('railCard-$gateCardPrefix$rival'), findsOneWidget, reason: 'the rival is a card of the rail');
    await tester.tap(_k('railCard-$gateCardPrefix$rival'));
    await tester.pump();
    await tester.tap(_k('railLock'));
    await tester.pump();
    expect(pick.lockedIds, contains(local));
    pick.close();
    await rig.t.until(() => controller.round != pick);
    expect(night.board.gate?.roadId, night.tokenOf(rival)?.roadId, reason: 'the gate stands on the rival\'s road');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
