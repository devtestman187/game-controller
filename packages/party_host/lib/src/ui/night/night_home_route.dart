import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../night/night_settings.dart';
import '../../night/party_night.dart';
import '../night_scoreboard_screen.dart';
import '../night_start_screen.dart';
import 'night_lobby_screen.dart';

/// What the host's first route shows.
enum NightHomeChoice {
  /// A night is running: its scoreboard, or its map in a City Rush night.
  scoreboard,

  /// The City Rush map lobby.
  lobby,

  /// The party night's start card.
  card,
}

/// Which body the host's first route shows. A running night (one with a round recorded) shows its scoreboard or map. Else
/// settings saved with City Rush off show the night card, and City Rush on, or nothing saved yet, show the lobby.
NightHomeChoice nightHomeChoice({required bool running, required bool saved, required bool cityRush}) {
  if (running) return NightHomeChoice.scoreboard;
  if (!saved || cityRush) return NightHomeChoice.lobby;
  return NightHomeChoice.card;
}

/// The host's first route (startseq slice 4a), in place of the game list: it picks its body by [nightHomeChoice]. It is
/// one route, so turning City Rush on or off in Settings swaps the body in place, and the host session, the join code and
/// the joined players, which are provider state, stay.
///
/// Other games, on the lobby, opens the game list above it.
class NightHomeRoute extends ConsumerStatefulWidget {
  const NightHomeRoute({super.key});

  @override
  ConsumerState<NightHomeRoute> createState() => _NightHomeRouteState();
}

class _NightHomeRouteState extends ConsumerState<NightHomeRoute> {
  @override
  void initState() {
    super.initState();
    // A first run takes City Rush as on from here; it changes a provider, so it waits for the first frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(nightSettingsProvider.notifier).useFirstRunDefault();
    });
  }

  @override
  Widget build(BuildContext context) {
    final cityRush = ref.watch(nightSettingsProvider.select((settings) => settings.cityRush));
    final night = ref.watch(partyNightProvider);
    final choice = nightHomeChoice(
      running: night != null && night.round > 0,
      saved: ref.read(nightSettingsProvider.notifier).hasSaved,
      cityRush: cityRush,
    );
    return switch (choice) {
      NightHomeChoice.scoreboard => const NightScoreboardScreen(),
      NightHomeChoice.lobby => const NightLobbyScreen(),
      NightHomeChoice.card => const NightStartScreen(),
    };
  }
}
