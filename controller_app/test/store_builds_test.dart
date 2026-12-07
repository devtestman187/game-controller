import 'package:controller/src/app_info.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/pump_app.dart';

void main() {
  group('store builds (M8)', () {
    testWidgets('"Try without a screen" shows the controls working with no host', (tester) async {
      final app = await pumpApp(tester);
      expect(find.text('Connect to a screen'), findsOneWidget);
      await tester.tap(find.byKey(const Key('tryWithoutTv')));
      await settle(tester);
      expect(find.text('Connect to a screen'), findsNothing);
      // The bar's chip said "Demo, no screen" before: the menu's connection row says it now.
      await tester.tap(find.byKey(const Key('floatingDots')));
      await settle(tester);
      expect(
        find.descendant(of: find.byKey(const Key('partyMenuTv')), matching: find.textContaining('Demo, no screen')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('partyMenuScrim')));
      await settle(tester);
      expect(find.text('Demo: a screen would get nothing pressed'), findsOneWidget);

      final a = await tester.startGesture(at(tester, const Key('faceButtons'), const Offset(0.5, 0.81)));
      await tester.pump();
      expect(find.textContaining('Demo: a screen would get A'), findsOneWidget);
      expect(app.haptics.ticks, isNotEmpty, reason: 'the phone still ticks');
      await a.up();
      await tester.pump();

      // Stick mode shows it too.
      await tester.tap(find.byKey(const Key('floatingDots')));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.byKey(const Key('partyMenuMode-sticks')));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byKey(const Key('demoReadout')), findsOneWidget);
      expect(tester.takeException(), isNull);

      // A TV connecting ends the demo.
      app.client.emit(connected);
      await tester.pump();
      expect(find.byKey(const Key('demoReadout')), findsNothing);
    });

    testWidgets('the demo row in the menu opens Connect, so a demo can always be left', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.byKey(const Key('tryWithoutTv')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('floatingDots')));
      await settle(tester);
      expect(tester.getSize(find.byKey(const Key('partyMenuTv'))).height, greaterThanOrEqualTo(48));
      await tester.tap(find.byKey(const Key('partyMenuTv')));
      await settle(tester);
      expect(find.text('Connect to a screen'), findsOneWidget);
    });

    testWidgets('Settings shows the version and links to the privacy policy and tester guide', (tester) async {
      await pumpApp(tester, paired: true);
      await openSettings(tester);
      await scrollTo(tester, find.byKey(const Key('privacyPolicy')));
      expect(find.text('Thumb Party $appVersion (dev)'), findsOneWidget);
      expect(find.textContaining('privacy.html'), findsOneWidget);
      expect(find.byKey(const Key('testerGuide')), findsOneWidget);
    });
  });
}
