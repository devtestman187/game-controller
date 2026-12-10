import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';

import 'support/host_harness.dart';
import 'support/night_harness.dart';

/// Polish B4: on a night's results bar End night stands at the bar's left edge,
/// far from Next, which keeps the right end (owner: "Move it to the other
/// side"). Pumped at the TV's 1920x1080; a phone host's bar has no End night.
void main() {
  const tv = Size(1920, 1080);

  Future<void> arenaBar(WidgetTester tester, {bool phoneHost = false}) async {
    final fake = await pumpHost(
      tester,
      screen: const StubHome(),
      size: tv,
      overrides: [if (phoneHost) endNightInMenuProvider.overrideWithValue(true)],
    );
    await neutral(tester, fake, ['p1']);
    await openNight(tester);
    appContainer(tester).read(partyNightProvider.notifier).start(length: NightLength.three, awards: threeAwards);
    await tapVisible(tester, find.byKey(const Key('nightBumper')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await readyUp(tester, fake);
    await roundStarted(tester);
    while (arenaSnapshot(tester).timeLeftMs! > 0) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  Future<void> puzzleBar(WidgetTester tester, {bool phoneHost = false}) async {
    final fake = await pumpHost(
      tester,
      screen: const StubHome(),
      size: tv,
      overrides: [if (phoneHost) endNightInMenuProvider.overrideWithValue(true)],
    );
    await neutral(tester, fake, ['p1']);
    await openNight(tester);
    appContainer(tester).read(partyNightProvider.notifier).start(length: NightLength.three, awards: threeAwards);
    await pickShapeRaceRound(tester);
    await tester.tap(find.byKey(const Key('puzzle-house')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    lockEveryPiece(tester);
    await endRound(tester);
  }

  void expectFarSide(WidgetTester tester) {
    final band = tester.getRect(find.byKey(const Key('hostFrameFooterBand')));
    final middle = band.center.dx;
    final endLeft = tester.getRect(find.byKey(const Key('endNight'))).left;
    final nextLeft = tester.getRect(find.byKey(const Key('next'))).left;
    expect(endLeft, lessThan(middle), reason: 'End night starts in the bar\'s left half ($endLeft, middle $middle)');
    expect(nextLeft, greaterThan(middle), reason: 'Next starts in the bar\'s right half ($nextLeft, middle $middle)');
  }

  testWidgets('arena results at 1920x1080: End night in the bar\'s left half, Next in the right', (tester) async {
    await arenaBar(tester);
    expectFarSide(tester);
  });

  testWidgets('arena results on a phone host: Next, no End night', (tester) async {
    await arenaBar(tester, phoneHost: true);
    expect(find.byKey(const Key('next')), findsOneWidget);
    expect(find.byKey(const Key('endNight')), findsNothing);
  });

  testWidgets('puzzle results at 1920x1080: End night in the bar\'s left half, Next in the right', (tester) async {
    await puzzleBar(tester);
    expectFarSide(tester);
  });

  testWidgets('puzzle results on a phone host: Next, no End night', (tester) async {
    await puzzleBar(tester, phoneHost: true);
    expect(find.byKey(const Key('next')), findsOneWidget);
    expect(find.byKey(const Key('endNight')), findsNothing);
  });
}
