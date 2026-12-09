// ignore_for_file: implementation_imports
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' as party;
import 'package:party_host/src/night/night_settings.dart' show NightPicker, NightSettings;

import '../support/host_app.dart';
import '../support/pump_app.dart';

/// S-play-here-night (docs/test/system-test-plan.md, startseq 4c): two host taps from Home reach the opening. The party_host
/// test file covers the lobby; this one drives the whole route from the controller app's Home.
Map<String, Object> _cityRushOn() => {
  'party_night_settings_v1': jsonEncode(
    const NightSettings(length: party.NightLength.five, cityRush: true, picker: NightPicker.host).toJson(),
  ),
};

void main() {
  // The puzzle files are read once, before any test runs (s9g).
  setUpAll(loadPuzzles);
  setUp(() {
    // The test binding blocks real WebSockets; the phone below joins over one (host_app.dart joinPhone).
    HttpOverrides.global = null;
  });

  testWidgets('S-play-here-night: 2 host taps from Home reach the opening', (tester) async {
    await pumpHostApp(tester, saved: _cityRushOn());
    var hostTaps = 0;
    Future<void> hostTap(Key key) async {
      hostTaps++;
      await tester.tap(find.byKey(key));
    }

    // Home: the "Host a game" button opens the start sheet. It is part of Home, not one of the host's two taps.
    await tester.tap(find.byKey(const Key('hostGame')));
    await settle(tester);

    // Host tap 1: Play here ("Show on this device") in the start sheet.
    await hostTap(const Key('hostOnDevice'));
    await settle(tester);
    // The first host's consent prompt is answered by the player; it is not a host tap.
    await answerConsent(tester);
    final host = hostOf(tester);
    await until(tester, () => host.started, () => 'The host did not start');
    await settle(tester);
    expect(
      find.byKey(const Key('nightLobby')),
      findsOneWidget,
      reason: 'City Rush saved on: Play here opens the map lobby',
    );

    // A phone joins (the phone's tap, not the host's). Show on this device has no own player, so Start needs a joined one.
    final p1 = await joinPhone(tester, host, 'p1');
    await settle(tester);
    expect(
      tester.widget<party.HostButton>(find.byKey(const Key('lobbyStart'))).onPressed,
      isNotNull,
      reason: 'one phone joined: Start is enabled',
    );

    // Host tap 2: Start night in the lobby.
    await hostTap(const Key('lobbyStart'));
    await until(
      tester,
      () => find.byKey(const Key('openingScreen')).evaluate().isNotEmpty,
      () => 'Start did not show the opening',
    );

    expect(
      hostTaps,
      2,
      reason: 'counted: Play here and Start night (Home\'s Host a game button is not counted, nor the phone\'s join)',
    );
    expect(find.byKey(const Key('openingScreen')), findsOneWidget);
    await tester.runAsync(p1.dispose);
    await tester.runAsync(host.dispose);
  });
}
