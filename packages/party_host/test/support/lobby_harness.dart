import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/city_audio_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/testing.dart';

import 'fake_city_audio_backend.dart';
import 'host_harness.dart';
import 'night_harness.dart';

/// Keys the map lobby is built to (startseq slice 4a).
const lobbyKey = Key('nightLobby');
const lobbyStartKey = Key('lobbyStart');
const lobbySettingsKey = Key('lobbySettings');
const lobbyOtherGamesKey = Key('lobbyOtherGames');
const lobbyPlayersKey = Key('lobbyPlayers');

/// A home screen whose one Play button opens the host's first route, [NightHomeRoute], under the games route name as the
/// host app does.
class LobbyHome extends ConsumerWidget {
  const LobbyHome({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(gameSoundsProvider);
    ref.watch(playerJoinedProvider);
    return Scaffold(
      key: const Key('home'),
      body: Center(
        child: HostButton(
          key: const Key('openPlay'),
          label: 'Play',
          icon: Icons.sports_esports_outlined,
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              settings: const RouteSettings(name: gamesRouteName),
              builder: (_) => const NightHomeRoute(),
            ),
          ),
        ),
      ),
    );
  }
}

/// Mounts [LobbyHome] with [players] remote phones joined and no saved night settings, unless [saved] is given, which is
/// saved first. Taps Play when [open]. [home] wraps the home screen, for a test that draws a picture of it.
Future<FakeHostService> pumpLobby(
  WidgetTester tester, {
  int players = 3,
  NightSettings? saved,
  List<Override> overrides = const [],
  Size size = const Size(960, 540),
  bool open = true,
  Widget Function(Widget home)? home,
}) async {
  final fake = await pumpHost(
    tester,
    screen: home == null ? const LobbyHome() : home(const LobbyHome()),
    size: size,
    hostPicks: false,
    overrides: [cityAudioBackendProvider.overrideWithValue(FakeCityAudioBackend()), ...overrides],
  );
  restoreLifecycle(tester);
  fake.removeController('p1');
  fake.removeController('p2');
  await joinPhones(tester, fake, players);
  if (saved != null) appContainer(tester).read(nightSettingsProvider.notifier).update(saved);
  if (open) {
    await tapVisible(tester, find.byKey(const Key('openPlay')));
    await tester.pumpAndSettle();
  }
  return fake;
}

/// Seats phones p1 to p[count] on [fake], at once.
Future<void> joinPhones(WidgetTester tester, FakeHostService fake, int count, {int from = 1}) async {
  for (var number = from; number < from + count; number++) {
    fake.state = withController(fake.state, phoneInfo('p$number', number));
  }
  fake.emit();
  await neutral(tester, fake, [for (var number = from; number < from + count; number++) 'p$number']);
}
