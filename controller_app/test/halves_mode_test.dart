import 'package:controller/src/gyro.dart';
import 'package:controller/src/layout_corner.dart';
import 'package:controller/src/ui/joined_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protocol/protocol.dart';

import 'support/pump_app.dart';

void main() {
  group('halves mode (wind-up rally controls)', () {
    final rally = GameLayoutMessage(modes: ['halves', 'dpad'], defaultMode: 'halves');

    Future<TestApp> inHalves(WidgetTester tester) async {
      final app = await pumpApp(tester, paired: true);
      app.client.emit(connected);
      await settle(tester);
      app.client.setLayout(rally);
      await settle(tester);
      return app;
    }

    Finder half(String side) => find.byKey(Key('halves$side'));

    testWidgets('the game turns the pad into a left and a right half, side by side, without saving it', (tester) async {
      final app = await inHalves(tester);
      expect(half('Left'), findsOneWidget);
      expect(half('Right'), findsOneWidget);
      expect(find.byKey(const Key('dpad')), findsNothing);
      final left = tester.getRect(half('Left'));
      final right = tester.getRect(half('Right'));
      expect(right.left - left.right, closeTo(8, 0.5), reason: 'a small gap between the two');
      expect(left.width, closeTo(right.width, 0.5));
      expect(left.width, greaterThan(60), reason: 'a big button');
      expect(app.prefs.getString('padMode'), isNull, reason: 'the player\'s own choice is untouched');
    });

    testWidgets('pressing the left half sends -1, letting go sends 0', (tester) async {
      final app = await inHalves(tester);
      final touch = await tester.startGesture(tester.getCenter(half('Left')));
      await tester.pump(const Duration(milliseconds: 20));
      expect(app.client.inputs.last, '-1,0');
      await touch.up();
      await tester.pump(const Duration(milliseconds: 20));
      expect(app.client.inputs.last, '0,0');
    });

    testWidgets('pressing the right half sends +1, letting go sends 0', (tester) async {
      final app = await inHalves(tester);
      final touch = await tester.startGesture(tester.getCenter(half('Right')));
      await tester.pump(const Duration(milliseconds: 20));
      expect(app.client.inputs.last, '1,0');
      await touch.up();
      await tester.pump(const Duration(milliseconds: 20));
      expect(app.client.inputs.last, '0,0');
    });

    testWidgets('both halves held: the newest touch wins, and the older one takes over when it lifts', (tester) async {
      final app = await inHalves(tester);
      final first = await tester.startGesture(tester.getCenter(half('Left')));
      await tester.pump(const Duration(milliseconds: 20));
      final second = await tester.startGesture(tester.getCenter(half('Right')));
      await tester.pump(const Duration(milliseconds: 20));
      expect(app.client.inputs.last, '1,0', reason: 'the right half is newest');
      await second.up();
      await tester.pump(const Duration(milliseconds: 20));
      expect(app.client.inputs.last, '-1,0', reason: 'the left finger is still down');
      await first.up();
      await tester.pump(const Duration(milliseconds: 20));
      expect(app.client.inputs.last, '0,0');
    });

    testWidgets('a game that lists halves offers it in the mode row', (tester) async {
      await inHalves(tester);
      await tester.tap(find.byKey(const Key('floatingDots')));
      await settle(tester);
      expect(find.byKey(const Key('partyMenuMode-halves')), findsOneWidget);
    });

    for (final (name, layout) in [
      ('a dpad-only game', GameLayoutMessage(modes: ['dpad'], defaultMode: 'dpad')),
      ('a game with no modes listed', GameLayoutMessage.standard()),
    ]) {
      testWidgets('$name never offers halves in the mode row', (tester) async {
        final app = await pumpApp(tester, paired: true);
        app.client.emit(connected);
        await settle(tester);
        app.client.setLayout(layout);
        await settle(tester);
        await tester.tap(find.byKey(const Key('floatingDots')));
        await settle(tester);
        expect(find.byKey(const Key('partyMenuMode-dpad')), findsOneWidget);
        expect(find.byKey(const Key('partyMenuMode-halves')), findsNothing);
      });
    }

    testWidgets('after the game, a game with no modes puts the pad back to the D-pad', (tester) async {
      final app = await inHalves(tester);
      app.client.setLayout(GameLayoutMessage.standard());
      await settle(tester);
      expect(half('Left'), findsNothing);
      expect(find.byKey(const Key('dpad')), findsOneWidget);
    });

    testWidgets('a game with no modes listed, after a halves game, never keeps the halves', (tester) async {
      final app = await inHalves(tester);
      app.client.setLayout(GameLayoutMessage(labels: {ControllerButton.a: 'Go'}));
      await settle(tester);
      expect(half('Left'), findsNothing);
      expect(find.byKey(const Key('dpad')), findsOneWidget);
    });

    testWidgets(
      'a halves game never saves halves as the player\'s mode, the saved D-pad stays and the game\'s end keeps it',
      (tester) async {
        final app = await pumpApp(tester, paired: true, saved: {'padMode': 'dpad'});
        app.client.emit(connected);
        await settle(tester);
        app.client.setLayout(rally);
        await settle(tester);
        expect(half('Left'), findsOneWidget);
        expect(app.prefs.getString('padMode'), 'dpad', reason: 'the halves layout is not saved');
        app.client.setLayout(GameLayoutMessage.standard());
        await settle(tester);
        expect(app.prefs.getString('padMode'), 'dpad', reason: 'after the game, still the saved D-pad');
      },
    );

    testWidgets('a halves default beats a saved D-pad, and after the game the phone returns to the D-pad', (
      tester,
    ) async {
      final app = await pumpApp(tester, paired: true, saved: {'padMode': 'dpad'});
      app.client.emit(connected);
      await settle(tester);
      app.client.setLayout(rally);
      await settle(tester);
      expect(half('Left'), findsOneWidget, reason: 'the game default wins over the saved D-pad');
      expect(find.byKey(const Key('dpad')), findsNothing);
      app.client.setLayout(GameLayoutMessage.standard());
      await settle(tester);
      expect(half('Left'), findsNothing);
      expect(find.byKey(const Key('dpad')), findsOneWidget, reason: 'back to the saved D-pad');
      expect(app.prefs.getString('padMode'), 'dpad');
    });

    test('the halves cover the left thumb area, so the game keeps clear of it', () {
      const box = Size(852, 393);
      final rects = leftPadRects(box, mode: PadMode.halves, mm: 6);
      expect(rects, [padLayoutClear(box, mm: 6).leftArea]);
    });
  });
}
