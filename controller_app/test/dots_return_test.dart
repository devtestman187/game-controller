import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protocol/protocol.dart';

import 'support/joined.dart';
import 'support/ob1b_rig.dart';
import 'support/pump_app.dart';

/// Play-test bug B2: the three dots were sometimes missing. The corner hides by design on a map screen and under a result
/// card; every path that ends such a hide must bring the dots back, and a hide with nothing on screen to explain it is
/// the bug.

Finder _dots() => find.byKey(const Key('floatingDots'));

const _result = ViewResult(outcome: ViewOutcome.win, points: 5, round: 1, of: 3, place: 1);

Future<void> _backAfterDrop(WidgetTester tester, TestApp app) async {
  app.client.emit(connected.reconnecting(attempt: 1));
  await settle(tester);
  app.client.emit(connected);
  await settle(tester);
}

void main() {
  group('the dots come back after the map', () {
    testWidgets('the shop shows no corner dots, and the round ending brings them back', (tester) async {
      final app = await pumpOb1b(tester, ob1bSizes['852x393']!);
      expect(_dots(), findsOneWidget, reason: 'before the stop');
      await ob1bStop(tester, app);
      expect(find.byKey(const Key('mapShop')), findsOneWidget);
      expect(_dots(), findsNothing, reason: 'by design: the rail has its own dots');
      app.client.choicesEnd(const ChoicesEndMessage(round: 1, result: 'save', count: 1, byDefault: false));
      await tester.pump();
      await tester.pump(const Duration(seconds: 10));
      await settle(tester);
      expect(find.byKey(const Key('mapShop')), findsNothing);
      expect(_dots(), findsOneWidget, reason: 'the map closed');
    });

    testWidgets('a game starting while the shop is up brings them back', (tester) async {
      final app = await pumpOb1b(tester, ob1bSizes['852x393']!);
      await ob1bStop(tester, app);
      expect(_dots(), findsNothing);
      app.client.viewStart(arenaStart());
      await settle(tester);
      expect(find.byKey(const Key('mapShop')), findsNothing);
      expect(_dots(), findsOneWidget);
    });

    testWidgets('a dropped link brings them back, and still shows them after the reconnect', (tester) async {
      final app = await pumpOb1b(tester, ob1bSizes['852x393']!);
      await ob1bStop(tester, app);
      expect(_dots(), findsNothing);
      app.client.emit(connected.reconnecting(attempt: 1));
      await settle(tester);
      expect(_dots(), findsOneWidget, reason: 'link down');
      app.client.emit(connected);
      await settle(tester);
      expect(_dots(), findsOneWidget, reason: 'link back');
    });

    testWidgets('the host going away brings them back', (tester) async {
      final app = await pumpOb1b(tester, ob1bSizes['852x393']!);
      await ob1bStop(tester, app);
      expect(_dots(), findsNothing);
      app.client.hostAway(30);
      await settle(tester);
      expect(_dots(), findsOneWidget);
    });

    testWidgets('a window too small for the map still shows the dots (the map is not drawn there)', (tester) async {
      final app = await pumpOb1b(tester, ob1bSizes['852x393']!);
      await ob1bStop(tester, app);
      expect(_dots(), findsNothing);
      tester.view.physicalSize = const Size(500, 400);
      await settle(tester);
      expect(find.byKey(const Key('tooSmall')), findsOneWidget);
      expect(find.byKey(const Key('mapShop')), findsNothing, reason: 'the map is not drawn in the small window');
      expect(_dots(), findsOneWidget, reason: 'the menu must stay reachable over the small-window message');
    });

    testWidgets('growing out of the too-small window on the map keeps the rail, and its end brings the dots', (
      tester,
    ) async {
      final app = await pumpOb1b(tester, const Size(500, 400));
      await ob1bStop(tester, app);
      expect(find.byKey(const Key('tooSmall')), findsOneWidget);
      expect(_dots(), findsOneWidget);
      tester.view.physicalSize = const Size(852, 393);
      await settle(tester);
      expect(find.byKey(const Key('tooSmall')), findsNothing);
      expect(find.byKey(const Key('mapShop')), findsOneWidget);
      app.client.viewStart(arenaStart());
      await settle(tester);
      expect(_dots(), findsOneWidget);
    });
  });

  group('the dots come back after a result card', () {
    testWidgets('the card hides them, and the next round brings them back', (tester) async {
      final app = await joined(tester);
      expect(_dots(), findsOneWidget);
      app.client.viewEnd(const ViewEndMessage(reason: ViewEndReason.finished, result: _result));
      await settle(tester);
      expect(_dots(), findsNothing, reason: 'by design: the card covers the screen');
      app.client.viewStart(arenaStart());
      await settle(tester);
      expect(_dots(), findsOneWidget);
    });

    testWidgets('a later end without a result brings them back', (tester) async {
      final app = await joined(tester);
      app.client.viewEnd(const ViewEndMessage(reason: ViewEndReason.finished, result: _result));
      await settle(tester);
      expect(_dots(), findsNothing);
      app.client.viewEnd(const ViewEndMessage(reason: ViewEndReason.finished));
      await settle(tester);
      expect(_dots(), findsOneWidget);
    });

    testWidgets('a dropped link brings them back, and they stay after the reconnect', (tester) async {
      final app = await joined(tester);
      app.client.viewEnd(const ViewEndMessage(reason: ViewEndReason.finished, result: _result));
      await settle(tester);
      expect(_dots(), findsNothing);
      await _backAfterDrop(tester, app);
      expect(_dots(), findsOneWidget);
    });

    testWidgets('a window too small for the pad shows the dots over a result card', (tester) async {
      final app = await joined(tester);
      app.client.viewEnd(const ViewEndMessage(reason: ViewEndReason.finished, result: _result));
      await settle(tester);
      tester.view.physicalSize = const Size(500, 400);
      await settle(tester);
      expect(find.byKey(const Key('tooSmall')), findsOneWidget);
      expect(find.byKey(const Key('resultDetail')), findsNothing, reason: 'the card is not drawn in the small window');
      expect(_dots(), findsOneWidget);
    });
  });

  group('the corner after the window grows', () {
    testWidgets('the too-small window shows the dots, and so does the pad after it grows', (tester) async {
      final app = await joined(tester, screen: const Size(500, 400));
      expect(find.byKey(const Key('tooSmall')), findsOneWidget);
      expect(_dots(), findsOneWidget);
      tester.view.physicalSize = const Size(852, 393);
      await settle(tester);
      expect(find.byKey(const Key('tooSmall')), findsNothing);
      expect(_dots(), findsOneWidget);
      expect(app.client.inputs, isEmpty);
    });
  });

  group('the dots at the lowest opacity', () {
    testWidgets('a saved opacity of 0.2 (the floor) leaves the dots drawn, faint and tappable over a game', (
      tester,
    ) async {
      final app = await pumpApp(tester, paired: true, saved: const {'controlsOpacity': 0.2});
      app.client.emit(connected);
      await settle(tester);
      app.client.nowMs = 1000;
      app.client.viewStart(arenaStart());
      await settle(tester);
      app.client.viewFrame(arenaFrame(0));
      await settle(tester);
      final faded = tester.widget<Opacity>(
        find.ancestor(of: find.byKey(const Key('floatingCorner')), matching: find.byType(Opacity)).first,
      );
      expect(faded.opacity, 0.2);
      await tester.tap(_dots());
      await settle(tester);
      expect(find.byKey(const Key('partyMenu')), findsOneWidget);
    });
  });
}
