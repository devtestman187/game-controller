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

import 'host_app.dart';
import 'pump_app.dart';

Finder _k(String key) => find.byKey(Key(key));

/// Hosts on this phone, starts a one-player City Rush night, plays game 1 and opens the stop on the night screen.
Future<PhoneHost> hostAtStop(WidgetTester tester) async {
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

/// Whether the City stop's choice round is paused now.
bool stopRoundPaused(WidgetTester tester) => hostContainer(tester).read(cityStopProvider)!.controller.round!.isPaused;
