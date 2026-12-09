import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/night_settings.dart';

import 'support/host_harness.dart';
import 'support/lobby_harness.dart';

/// Start sequence slice 5: Other games and Settings on the map lobby open with the toy wipe (ToyWipeRoute). Its cover
/// phase paints the stripes under the key toyWipeStripes, which no plain page route draws, so the key shows the wipe ran.
const _cityRush = NightSettings(length: NightLength.five, cityRush: true, picker: NightPicker.host);

void main() {
  testWidgets('lobby: Other games opens the games screen through the toy wipe', (tester) async {
    await pumpLobby(tester, saved: _cityRush);
    await tapVisible(tester, find.byKey(lobbyOtherGamesKey));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.byKey(const Key('toyWipeStripes')), findsOneWidget, reason: 'the wipe covers the lobby');
    await tester.pumpAndSettle();
    expect(find.byType(GamesScreen), findsOneWidget, reason: 'Other games opens the game list');
  });

  testWidgets('lobby: Settings opens the setup screen through the toy wipe', (tester) async {
    await pumpLobby(tester, saved: _cityRush);
    await tapVisible(tester, find.byKey(lobbySettingsKey));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.byKey(const Key('toyWipeStripes')), findsOneWidget, reason: 'the wipe covers the lobby');
    await tester.pumpAndSettle();
    expect(find.byType(NightSetupScreen), findsOneWidget, reason: 'Settings opens the setup screen');
  });
}
