// The host phone's night is started and run to a City stop through the host's own providers, as party_host's rig does.
// ignore_for_file: implementation_imports
import 'package:controller/src/host/phone_host.dart' show PhoneHost;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/game_kit.dart' show RoundResult;
import 'package:party_host/party_host.dart' as party;
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:party_host/src/night/night_settings.dart';

import 'support/host_app.dart';
import 'support/pump_app.dart';
import 'support/test_font.dart';

/// Whether the cases are skipped: the host menu and the hidden bar come with A5. Taken off in A5, which makes them run.
const _skip = true; // until A5

Finder _k(String key) => find.byKey(Key(key));

/// The rows of the host menu (P1m), by key. Pause is left out: it is shown only if the pause does something at a stop, which
/// A5 finds out first.
const _menuRows = [
  'hostMenuCode',
  'hostMenuTv',
  'hostMenuMode',
  'hostMenuSettings',
  'hostMenuDiagnostics',
  'hostMenuEndNight',
  'hostMenuStopHosting',
];

/// Hosts on this phone, starts a one-player City Rush night, plays game 1 and opens the stop on the night screen.
Future<PhoneHost> _atStop(WidgetTester tester) async {
  final host = await enterHostMode(tester);
  final container = hostContainer(tester);
  final me = container.read(party.gamePlayersProvider).single.id;
  const settings = NightSettings(length: party.NightLength.five, cityRush: true, picker: NightPicker.host);
  container.read(nightSettingsProvider.notifier).update(settings);
  container
      .read(party.partyNightProvider.notifier)
      .start(
        length: party.NightLength.five,
        awards: const [party.NightAward.bestHelper, party.NightAward.comeback, party.NightAward.sharpshooter],
      );
  final flow = container.read(nightFlowControllerProvider)!;
  flow.startNow();
  container
      .read(party.partyNightProvider.notifier)
      .recordRound(RoundResult(game: 'puzzle', winners: {me}, points: {me: 1}));
  flow
    ..roundEnded()
    ..next()
    ..next();
  await until(tester, () => container.read(cityStopProvider) != null, () => 'The stop did not open');
  await settle(tester);
  await tester.tap(_k('pickPartyNight'));
  await settle(tester);
  return host;
}

/// map-home Part A, MH2 on a phone host (docs/test/system-test-plan.md): on a map screen there is no top bar strip and the
/// three dots open the host menu with its rows; End night asks first; Back asks; the strip is back on a screen that is not
/// a map. The menu's keys are `hostMenu` and the rows in [_menuRows]. Written before A5, so every case but the last fails
/// until then.
void main() {
  setUpAll(loadHostFonts);
  setUpAll(loadPuzzles);
  setUpAll(loadIconFont);

  testWidgets('MH2: on the stop the top bar strip is gone and the dots open the host menu with its rows', (
    tester,
  ) async {
    await pumpHostApp(tester);
    final host = await _atStop(tester);
    expect(_k('mapShopRail'), findsOneWidget, reason: 'the host phone\'s stop is the map screen');
    expect(_k('hostFrameBarStrip'), findsNothing, reason: 'no strip over a map screen');
    expect(_k('moreMenu').hitTestable(), findsNothing, reason: 'and no top bar');
    await tester.tap(_k('railDots'));
    await settle(tester);
    expect(_k('hostMenu'), findsOneWidget);
    for (final row in _menuRows) {
      expect(_k(row), findsOneWidget, reason: row);
    }
    expect(tester.takeException(), isNull);
    await tester.runAsync(host.dispose);
  }, skip: _skip);

  testWidgets('MH2: End night asks first, and Back asks too', (tester) async {
    await pumpHostApp(tester);
    final host = await _atStop(tester);
    await tester.tap(_k('railDots'));
    await settle(tester);
    await tester.tap(_k('hostMenuEndNight'));
    await settle(tester);
    expect(find.byType(party.NightLeaveDialog), findsOneWidget, reason: 'End night asks');
    expect(hostContainer(tester).read(party.partyNightProvider), isNotNull, reason: 'the night still runs');
    await tester.tapAt(const Offset(4, 4));
    await settle(tester);
    expect(find.byType(party.NightLeaveDialog), findsNothing, reason: 'No leaves the night running');
    await tester.pageBack();
    await settle(tester);
    expect(find.byType(party.NightLeaveDialog), findsOneWidget, reason: 'Back asks');
    expect(hostContainer(tester).read(party.partyNightProvider), isNotNull, reason: 'the night still runs');
    expect(tester.takeException(), isNull);
    await tester.runAsync(host.dispose);
  }, skip: _skip);

  testWidgets('MH2: the strip is back on a screen that is not a map', (tester) async {
    await pumpHostApp(tester);
    final host = await enterHostMode(tester);
    expect(find.byType(party.GamesScreen), findsOneWidget);
    expect(_k('hostFrameBarStrip'), findsOneWidget, reason: 'the picker is not a map screen');
    expect(tester.takeException(), isNull);
    await tester.runAsync(host.dispose);
  });
}
