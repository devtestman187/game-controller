import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' as party;

import 'support/host_app.dart';
import 'support/host_stop.dart';
import 'support/pump_app.dart';
import 'support/test_font.dart';

Finder _k(String key) => find.byKey(Key(key));

/// The rows of the host menu (P1m), by key. Pause is left out: it is shown only if the pause does something at a stop, which
/// A5 finds out first.
const _menuRows = [
  'partyMenuCode',
  'partyMenuTv',
  'partyMenuMode',
  'partyMenuSettings',
  'partyMenuDiagnostics',
  'partyMenuEndNight',
  'partyMenuStopHosting',
];

/// map-home Part A, MH2 on a phone host (docs/test/system-test-plan.md): on a map screen there is no top bar strip and the
/// three dots open the host menu with its rows; End night asks first; Back asks; the strip is back on a screen that is not
/// a map. The menu's keys are `partyMenu` and the rows in [_menuRows]. Written before A5, so every case but the last fails
/// until then.
void main() {
  setUpAll(loadHostFonts);
  setUpAll(loadPuzzles);
  setUpAll(loadIconFont);

  testWidgets('MH2: on the stop the top bar strip is gone and the dots open the host menu with its rows', (
    tester,
  ) async {
    await pumpHostApp(tester);
    final host = await hostAtStop(tester);
    expect(_k('mapShopRail'), findsOneWidget, reason: 'the host phone\'s stop is the map screen');
    expect(_k('hostFrameBarStrip'), findsNothing, reason: 'no strip over a map screen');
    expect(_k('floatingDots'), findsNothing, reason: 'and no corner: the rail has the dots');
    await tester.tap(_k('railDots'));
    await settle(tester);
    expect(_k('partyMenu'), findsOneWidget);
    for (final row in _menuRows) {
      expect(_k(row), findsOneWidget, reason: row);
    }
    expect(tester.takeException(), isNull);
    // A stop that still runs keeps the host from stopping: the night ends first, as the A5a cases do.
    hostContainer(tester).read(party.partyNightProvider.notifier).end();
    await settle(tester);
    await tester.runAsync(host.dispose);
  });

  testWidgets(
    'MH2: the menu is a card under the dots with a pointer, not a full-height panel, and the map shows round it',
    (tester) async {
      await pumpHostApp(tester);
      final host = await hostAtStop(tester);
      final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
      final dots = tester.getRect(_k('railDots'));
      await tester.tap(_k('railDots'));
      await settle(tester);
      final card = tester.getRect(_k('partyMenu'));
      expect(card.height, lessThan(screen.height * 0.8), reason: 'not full height: $card');
      expect(card.width, lessThan(screen.width * 0.5), reason: 'the map shows on its left: $card');
      expect(card.top, greaterThanOrEqualTo(dots.bottom), reason: 'under the dots button');
      expect(card.right, closeTo(dots.right, 2), reason: 'lined up with the dots button');
      expect(card.bottom, lessThanOrEqualTo(screen.height), reason: 'inside the screen');
      expect(_k('partyMenuPointer'), findsOneWidget, reason: 'a small pointer up to the dots');
      expect(tester.getCenter(_k('partyMenuPointer')).dx, closeTo(dots.center.dx, 2), reason: 'under the dots');
      expect(tester.getRect(_k('partyMenuStopHosting')).height, greaterThan(47.9));
      expect(tester.takeException(), isNull);
      hostContainer(tester).read(party.partyNightProvider.notifier).end();
      await settle(tester);
      await tester.runAsync(host.dispose);
    },
  );

  testWidgets('MH2: End night asks first, and Back asks too', (tester) async {
    await pumpHostApp(tester);
    final host = await hostAtStop(tester);
    await tester.tap(_k('railDots'));
    await settle(tester);
    await tester.tap(_k('partyMenuEndNight'));
    await settle(tester);
    expect(find.byType(party.NightLeaveDialog), findsOneWidget, reason: 'End night asks');
    expect(hostContainer(tester).read(party.partyNightProvider), isNotNull, reason: 'the night still runs');
    await tester.tapAt(const Offset(4, 4));
    await settle(tester);
    expect(find.byType(party.NightLeaveDialog), findsNothing, reason: 'No leaves the night running');
    // The map screen is full-bleed, so there is no header arrow: Back is the system's own (Android's Back key).
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byType(party.NightLeaveDialog), findsOneWidget, reason: 'Back asks');
    expect(hostContainer(tester).read(party.partyNightProvider), isNotNull, reason: 'the night still runs');
    expect(tester.takeException(), isNull);
    // A stop that still runs keeps the host from stopping: the night ends first, as the A5a cases do.
    hostContainer(tester).read(party.partyNightProvider.notifier).end();
    await settle(tester);
    await tester.runAsync(host.dispose);
  });

  testWidgets('MH2: the strip is back on a screen that is not a map', (tester) async {
    await pumpHostApp(tester);
    final host = await enterHostMode(tester);
    expect(find.byType(party.GamesScreen), findsOneWidget);
    expect(_k('floatingDots'), findsOneWidget, reason: 'the picker is not a map screen: the corner is back');
    expect(tester.takeException(), isNull);
    await tester.runAsync(host.dispose);
  });
}
