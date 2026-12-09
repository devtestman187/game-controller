// ignore_for_file: implementation_imports
import 'dart:convert';
import 'dart:io';

import 'package:controller/src/host/host_start_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/game_kit.dart';
import 'package:party_host/party_host.dart' as party;
import 'package:party_host/src/night/night_settings.dart' show NightPicker, NightSettings;

import '../support/host_app.dart';
import '../support/pump_app.dart';

/// S-display-here (docs/test/system-test-plan.md, startseq cases): the map lobby by touch on a Display here host
/// (`controls: false`), reached with `HostChoice.onDevice`. The lobby is the host's first route when City Rush is saved on.
Map<String, Object> _cityRushOn() => {
  'party_night_settings_v1': jsonEncode(
    const NightSettings(length: party.NightLength.five, cityRush: true, picker: NightPicker.host).toJson(),
  ),
};

const _lobby = Key('nightLobby');
const _lobbyStart = Key('lobbyStart');

/// The app's one container, where the party host's night lives (host_app.dart).
ProviderContainer _appContainer(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));

void main() {
  // The puzzle files are read once, before any test runs (s9g).
  setUpAll(loadPuzzles);
  setUp(() {
    // The test binding blocks real WebSockets; the phones below join over one (host_app.dart joinPhone).
    HttpOverrides.global = null;
  });

  testWidgets('S-display-here: with 0 players Start is disabled', (tester) async {
    await pumpHostApp(tester, saved: _cityRushOn());
    final host = await enterHostMode(tester, choice: HostChoice.onDevice, gameList: false);

    expect(find.byKey(_lobby), findsOneWidget, reason: 'City Rush saved on: the map lobby is the first route');
    expect(tester.widget<party.HostButton>(find.byKey(_lobbyStart)).onPressed, isNull, reason: 'nobody has joined');
    await tester.runAsync(host.dispose);
  });

  testWidgets('S-display-here: with 2 phones joined, Start is enabled and reaches the opening', (tester) async {
    await pumpHostApp(tester, saved: _cityRushOn());
    final host = await enterHostMode(tester, choice: HostChoice.onDevice, gameList: false);
    final p1 = await joinPhone(tester, host, 'p1');
    final p2 = await joinPhone(tester, host, 'p2');
    await settle(tester);

    expect(tester.widget<party.HostButton>(find.byKey(_lobbyStart)).onPressed, isNotNull, reason: '2 phones joined');
    await tester.tap(find.byKey(_lobbyStart));
    await until(
      tester,
      () => find.byKey(const Key('openingScreen')).evaluate().isNotEmpty,
      () => 'Start did not show the opening',
    );
    expect(find.byKey(const Key('openingScreen')), findsOneWidget);
    await tester.runAsync(() => Future.wait([p1.dispose(), p2.dispose()]));
    await tester.runAsync(host.dispose);
  });

  testWidgets('S-display-here: with City Rush off, Display here shows the night card', (tester) async {
    await pumpHostApp(tester, saved: savedCityRushOff());
    final host = await enterHostMode(tester, choice: HostChoice.onDevice, gameList: false);

    expect(find.byType(party.NightStartScreen), findsOneWidget, reason: 'City Rush off: the night card');
    expect(find.byKey(_lobby), findsNothing);
    await tester.runAsync(host.dispose);
  });

  testWidgets('S-display-here: with a running night, Display here shows that night\'s map', (tester) async {
    await pumpHostApp(tester, saved: _cityRushOn());
    final host = await enterHostMode(tester, choice: HostChoice.onDevice, gameList: false);
    final p1 = await joinPhone(tester, host, 'p1');
    final p2 = await joinPhone(tester, host, 'p2');
    _appContainer(tester).read(party.partyNightProvider.notifier)
      ..start(
        length: party.NightLength.five,
        awards: const [party.NightAward.bestHelper, party.NightAward.comeback, party.NightAward.sharpshooter],
      )
      ..recordRound(RoundResult(game: 'puzzle', winners: {'p1'}, points: {'p1': 3, 'p2': 2}, stats: const {}));
    await settle(tester);

    expect(find.byKey(const Key('nightMapHome')), findsOneWidget, reason: 'the running City Rush night\'s map');
    expect(find.byKey(_lobby), findsNothing);
    await tester.runAsync(() => Future.wait([p1.dispose(), p2.dispose()]));
    await tester.runAsync(host.dispose);
  });

  testWidgets('S-display-here: the consent prompt is shown above the lobby on first host', (tester) async {
    await pumpHostApp(tester, saved: _cityRushOn());
    await tester.tap(find.byKey(const Key('hostGame')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('hostOnDevice')));
    await settle(tester);
    final host = hostOf(tester);

    expect(find.byKey(const Key('consentDialog')), findsOneWidget, reason: 'the first host asks (B-023)');
    expect(find.byKey(_lobby), findsOneWidget, reason: 'the lobby is behind the prompt');
    await tester.runAsync(host.dispose);
  });
}
