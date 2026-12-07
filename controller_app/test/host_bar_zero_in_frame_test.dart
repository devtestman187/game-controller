import 'package:controller/src/ui/controller_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' as party;

import 'support/host_app.dart';
import 'support/pump_app.dart';

void main() {
  setUpAll(loadPuzzles);

  testWidgets('the level list\'s title bar starts at the frame\'s top, with no phone bar above it', (tester) async {
    await pumpHostApp(tester);
    await reachConnect(tester);
    final host = await enterHostMode(tester);
    await tester.tap(find.byKey(const Key('pickShapeRace')));
    await untilShown(tester, find.byType(party.ShapeRaceScreen), 'The Shape Race screen');
    await settle(tester);

    // The bar is gone (topbar1): the frame starts at the screen's top, and the
    // level list's title bar starts there too. The gate zeroes the provider
    // inside the frame, so no strip is reserved above it: 0.
    final bar = tester.getRect(
      find.descendant(of: find.byType(party.ShapeRaceScreen), matching: find.byKey(const Key('hostTitleBar'))),
    );
    expect(
      bar.top,
      closeTo(0, 1e-6),
      reason: 'the title bar starts at the frame\'s top (0), with no phone bar strip above it',
    );

    await tester.runAsync(host.dispose);
  });

  testWidgets('the bar\'s height reads 0 inside the frame and outside it, and the corner keeps its room', (
    tester,
  ) async {
    await pumpHostApp(tester);
    await reachConnect(tester);
    final host = await enterHostMode(tester);
    await tester.tap(find.byKey(const Key('pickShapeRace')));
    await untilShown(tester, find.byType(party.ShapeRaceScreen), 'The Shape Race screen');
    await settle(tester);

    final inside = ProviderScope.containerOf(tester.element(find.byType(party.ShapeRaceScreen)));
    expect(
      inside.read(party.hostBarHeightProvider),
      0,
      reason: 'the gate\'s strip is the bar\'s room inside the frame',
    );
    final picker = ProviderScope.containerOf(tester.element(find.byType(party.GamesScreen, skipOffstage: false)));
    expect(picker.read(party.hostBarHeightProvider), 0, reason: 'every host screen in the frame reads no bar');
    final outside = ProviderScope.containerOf(tester.element(find.byType(ControllerScreen).first));
    expect(outside.read(party.hostBarHeightProvider), 0, reason: 'there is no bar strip over the frame either');
    expect(
      outside.read(party.hostCornerInsetProvider),
      greaterThan(0),
      reason: 'the floating corner over the frame still takes its room (the header keeps clear of it)',
    );

    await tester.runAsync(host.dispose);
  });
}
