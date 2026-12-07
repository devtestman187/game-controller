import 'package:controller/src/host/host_start_sheet.dart';
import 'package:controller/src/ui/diagnostics_screen.dart';
import 'package:controller/src/ui/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' as party;

import 'support/host_app.dart';
import 'support/joined.dart';
import 'support/pump_app.dart';
import 'support/test_font.dart';

/// The two palettes the phone can be set to.
const _palettes = ['sunny', 'night'];

/// The smallest touch target the corner's buttons keep, in dp.
const _minTargetDp = 48.0;

Future<void> _pump(WidgetTester tester, {required bool tv, required String palette}) async {
  await pumpApp(
    tester,
    paired: true,
    saved: {'look.choice': palette},
    extra: [if (tv) party.toyTvProvider.overrideWithValue(true)],
  );
}

void main() {
  setUpAll(loadPuzzles);
  // The menu the dots open is laid out in the look's own fonts; the box font is wider and overflows its code row.
  setUpAll(loadHostFonts);

  for (final tv in [false, true]) {
    for (final palette in _palettes) {
      final look = '${tv ? 'TV' : 'menu'} look, $palette';

      testWidgets('the floating dots are one button of at least 48x48 dp in the $look', (tester) async {
        await _pump(tester, tv: tv, palette: palette);
        final dots = find.byKey(const Key('floatingDots'));
        expect(dots, findsOneWidget);
        expect(find.bySemanticsLabel('More'), findsOneWidget);
        final size = tester.getSize(dots);
        expect(size.width, greaterThanOrEqualTo(_minTargetDp), reason: 'width $size');
        expect(size.height, greaterThanOrEqualTo(_minTargetDp), reason: 'height $size');
        expect(find.byTooltip('Settings'), findsNothing, reason: 'Settings is in the menu, not on the corner');
        expect(find.byTooltip('Diagnostics'), findsNothing, reason: 'Diagnostics is in the menu, not on the corner');
      });

      testWidgets('the dots open a menu that lists Settings above Diagnostics in the $look', (tester) async {
        await _pump(tester, tv: tv, palette: palette);
        await tester.tap(find.byKey(const Key('floatingDots')));
        await settle(tester);
        final settings = find.byKey(const Key('partyMenuSettings'));
        final diagnostics = find.byKey(const Key('partyMenuDiagnostics'));
        expect(settings, findsOneWidget);
        expect(diagnostics, findsOneWidget);
        expect(tester.getTopLeft(settings).dy, lessThan(tester.getTopLeft(diagnostics).dy));
      });

      testWidgets('the menu opens Settings in the $look', (tester) async {
        await _pump(tester, tv: tv, palette: palette);
        await tester.tap(find.byKey(const Key('floatingDots')));
        await settle(tester);
        await tester.tap(find.byKey(const Key('partyMenuSettings')));
        await settle(tester);
        await settle(tester);
        expect(find.byType(SettingsScreen), findsOneWidget);
      });

      testWidgets('the menu opens Diagnostics in the $look', (tester) async {
        await _pump(tester, tv: tv, palette: palette);
        await tester.tap(find.byKey(const Key('floatingDots')));
        await settle(tester);
        await tester.tap(find.byKey(const Key('partyMenuDiagnostics')));
        await settle(tester);
        await settle(tester);
        expect(find.byType(DiagnosticsScreen), findsOneWidget);
      });
    }
  }

  testWidgets('a game screen has the same floating dots', (tester) async {
    final app = await pumpApp(tester, paired: true);
    app.client.emit(connected);
    await settle(tester);
    app.client.nowMs = 1000;
    app.client.viewStart(arenaStart());
    await settle(tester);
    app.client.viewFrame(arenaFrame(0));
    await settle(tester);
    expect(find.byKey(const Key('floatingDots')), findsOneWidget);
    expect(find.byTooltip('Diagnostics'), findsNothing);
    await openDiagnostics(tester);
    expect(find.byType(DiagnosticsScreen), findsOneWidget);
  });

  testWidgets('"Show on this device" has the floating dots and opens Diagnostics from the menu', (tester) async {
    await pumpHostApp(tester);
    final host = await enterHostMode(tester, choice: HostChoice.onDevice);
    expect(find.byKey(const Key('floatingDots')), findsOneWidget);
    expect(find.byTooltip('Settings'), findsNothing);
    expect(find.byTooltip('Diagnostics'), findsNothing, reason: 'Diagnostics is in the menu, not on the corner');
    await openDiagnostics(tester);
    expect(find.byType(DiagnosticsScreen), findsOneWidget);
    await tester.runAsync(host.dispose);
  });
}
