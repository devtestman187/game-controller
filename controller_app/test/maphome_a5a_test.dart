import 'dart:async';

import 'package:controller/src/ui/diagnostics_screen.dart';
import 'package:controller/src/ui/host_menu.dart';
import 'package:controller/src/ui/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' as party;
import 'package:protocol/protocol.dart' show ControllerButton;

import 'support/host_app.dart';
import 'support/host_stop.dart';
import 'support/pump_app.dart';
import 'support/test_font.dart';

Finder _k(String key) => find.byKey(Key(key));

/// Pushes [screen] on the host's navigator, over the game picker.
Future<void> _push(WidgetTester tester, Widget screen) async {
  final context = tester.element(find.byType(Scaffold).last);
  unawaited(Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen)));
  await settle(tester);
}

/// The menu on a plain page, closed by popping it.
Widget _menu() => Scaffold(
  body: Builder(builder: (context) => HostMenu(onClose: () => Navigator.of(context).pop())),
);

/// map-home slice A5a: what A5 needs that does not wait for the shared rail. `mapScreenProvider` and its mark, the strip
/// and the phone's bar going away while a map screen is mounted, the host menu on its own, and what Start does at a stop.
void main() {
  setUpAll(loadHostFonts);
  setUpAll(loadPuzzles);
  setUpAll(loadIconFont);

  testWidgets('a mounted MapScreenMark sets mapScreenProvider, and unmounting clears it', (tester) async {
    await pumpHostApp(tester);
    final host = await enterHostMode(tester);
    final container = hostContainer(tester);
    expect(container.read(party.mapScreenProvider), isFalse);
    await _push(tester, const party.MapScreenMark(child: Scaffold()));
    expect(container.read(party.mapScreenProvider), isTrue);
    Navigator.of(tester.element(find.byType(Scaffold).last)).pop();
    await settle(tester);
    expect(container.read(party.mapScreenProvider), isFalse);
    await tester.runAsync(host.dispose);
  });

  testWidgets('the strip over the frame and the phone\'s bar are gone while a map screen is mounted, and come back', (
    tester,
  ) async {
    await pumpHostApp(tester);
    final host = await enterHostMode(tester);
    expect(_k('hostFrameBarStrip'), findsOneWidget);
    expect(_k('moreMenu'), findsOneWidget);
    await _push(tester, const party.MapScreenMark(child: Scaffold()));
    expect(_k('hostFrameBarStrip'), findsNothing, reason: 'no strip over a map screen');
    expect(_k('moreMenu'), findsNothing, reason: 'and no bar');
    final frame = tester.getRect(find.byType(party.HostFrame));
    expect(frame.top, 0, reason: 'the frame starts at the top of the screen');
    Navigator.of(tester.element(find.byType(Scaffold).last)).pop();
    await settle(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(_k('hostFrameBarStrip'), findsOneWidget);
    expect(_k('moreMenu'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.runAsync(host.dispose);
  });

  testWidgets('the host menu has its rows, the pairing code, and no Pause row', (tester) async {
    await pumpHostApp(tester);
    final host = await enterHostMode(tester);
    await _push(tester, _menu());
    expect(_k('hostMenu'), findsOneWidget);
    for (final row in [
      'hostMenuCode',
      'hostMenuTv',
      'hostMenuMode',
      'hostMenuSettings',
      'hostMenuDiagnostics',
      'hostMenuEndNight',
      'hostMenuStopHosting',
    ]) {
      expect(_k(row), findsOneWidget, reason: row);
    }
    expect(
      find.descendant(
        of: _k('hostMenuCode'),
        matching: find.textContaining(hostContainer(tester).read(party.hostStateProvider).host.pairingCode),
      ),
      findsOneWidget,
    );
    expect(_k('hostMenuPause'), findsNothing, reason: 'Start does nothing at a stop (see the next case)');
    for (final row in ['hostMenuSettings', 'hostMenuDiagnostics', 'hostMenuEndNight', 'hostMenuStopHosting']) {
      expect(tester.getRect(_k(row)).height, greaterThan(47.9), reason: '$row is a thumb-sized target');
    }
    expect(tester.takeException(), isNull);
    await tester.runAsync(host.dispose);
  });

  testWidgets('Settings and Diagnostics open their screens from the host menu', (tester) async {
    await pumpHostApp(tester);
    final host = await enterHostMode(tester);
    await _push(tester, _menu());
    await tester.tap(_k('hostMenuSettings'));
    await settle(tester);
    expect(find.byType(SettingsScreen), findsOneWidget);
    Navigator.of(tester.element(find.byType(SettingsScreen))).pop();
    await settle(tester);
    await _push(tester, _menu());
    await tester.tap(_k('hostMenuDiagnostics'));
    await settle(tester);
    expect(find.byType(DiagnosticsScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.runAsync(host.dispose);
  });

  testWidgets('Stop hosting in the host menu stops the host', (tester) async {
    await pumpHostApp(tester);
    final host = await enterHostMode(tester);
    await _push(tester, _menu());
    await tester.tap(_k('hostMenuStopHosting'));
    await until(tester, () => !host.live, () => 'The host did not stop');
    await settle(tester);
    expect(host.live, isFalse);
    await tester.runAsync(host.dispose);
  });

  testWidgets('End night in the host menu asks first: No keeps the night, Yes ends it', (tester) async {
    await pumpHostApp(tester);
    final host = await hostAtStop(tester);
    final container = hostContainer(tester);
    await _push(tester, _menu());
    await tester.tap(_k('hostMenuEndNight'));
    await settle(tester);
    expect(_k('endNightDialog'), findsOneWidget, reason: 'it asks');
    expect(container.read(party.partyNightProvider), isNotNull);
    await tester.tap(_k('endNightNo'));
    await settle(tester);
    expect(_k('endNightDialog'), findsNothing);
    expect(container.read(party.partyNightProvider), isNotNull, reason: 'No keeps the night');
    await tester.tap(_k('hostMenuEndNight'));
    await settle(tester);
    await tester.tap(_k('endNightYes'));
    await settle(tester);
    expect(container.read(party.partyNightProvider), isNull, reason: 'Yes ends it');
    await tester.runAsync(host.dispose);
  });

  testWidgets('at a City stop the phone\'s Start does nothing: no Start button in the bar, no pause, no menu', (
    tester,
  ) async {
    await pumpHostApp(tester);
    final host = await hostAtStop(tester);
    expect(_k('barStart'), findsNothing, reason: 'the bar at a stop has no Start');
    final round = ProviderScope.containerOf(tester.element(find.byType(party.NightScoreboardScreen)));
    final client = ownClientOf(host);
    client.sendInput({ControllerButton.start});
    await tester.pump(const Duration(milliseconds: 100));
    client.sendInput({});
    await settle(tester);
    expect(find.text('Resume'), findsNothing, reason: 'no pause menu opens');
    expect(round.read(party.roundPhaseProvider).value, party.RoundPhase.none);
    expect(stopRoundPaused(tester), isFalse, reason: 'the stop\'s round is not paused');
    expect(tester.takeException(), isNull);
    hostContainer(tester).read(party.partyNightProvider.notifier).end();
    await settle(tester);
    await tester.runAsync(host.dispose);
  });
}
