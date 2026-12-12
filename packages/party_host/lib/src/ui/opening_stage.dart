import 'package:connection/connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:toy_look/toy_look.dart';

import '../city/art/city_scene.dart';
import '../city/art/city_token_glide.dart';
import '../city/city_audio.dart';
import '../night/city_audio_provider.dart';
import '../night/opening_plan.dart';
import '../providers.dart';
import '../text/night_text.dart';
import 'lobby_music.dart';
import 'opening_screen.dart';

/// The opening's screen with its music: the City theme plays and the lobby's loop is held silent while it is up, so
/// the two never overlap (as the map stop does). Nothing reads the City audio before the opening is built.
///
/// On the way out the theme fades for 300 ms and the hold is released once, however the opening ended (its end,
/// Skip, or its route being removed).
class OpeningStage extends ConsumerStatefulWidget {
  const OpeningStage({
    super.key,
    required this.plan,
    required this.snapshot,
    this.glideFrom = const {},
    this.nexts = const Stream<String>.empty(),
    this.skips = const Stream<String>.empty(),
  });

  /// A Skip from a joined phone (the sending controller's id); each ends the opening as a host Skip does. Default: none.
  final Stream<String> skips;

  /// A Next from a joined phone (the sending controller's id); each steps the opening one card. Default: none.
  final Stream<String> nexts;

  /// The tiles the tokens stood on before the opening (the map lobby's Plaza spots); they glide to their start roads.
  final Map<String, CityTokenSpot> glideFrom;

  /// What the opening shows, frozen when the night started.
  final OpeningPlan plan;

  /// The city it draws.
  final CitySnapshot snapshot;

  @override
  ConsumerState<OpeningStage> createState() => _OpeningStageState();
}

class _OpeningStageState extends ConsumerState<OpeningStage> {
  late final HostMusic _music;
  late final void Function(String) _log;
  CityAudio? _audio;

  @override
  void initState() {
    super.initState();
    // Both are kept here, since dispose can't read providers.
    _log = ref.read(logProvider).sink('host');
    _music = ref.read(lobbyMusicProvider)..holdSilent();
    try {
      final CityAudio audio = ref.read(cityAudioProvider);
      _audio = audio;
      audio.setLeadUp(true);
      audio.startTheme();
    } catch (e) {
      // The sound engine is not up: the opening still plays, without its music.
      _log('Opening music not started: $e');
    }
  }

  @override
  void dispose() {
    // A map under the opening that holds the city theme takes it over as it is: nothing stops and nothing restarts.
    // Without one (game 1 follows), the theme fades out over 1 s, and the lobby's loop waits for the fade to end.
    final handOver = _music.cityHolds > 0;
    try {
      if (handOver) {
        _audio?.setLeadUp(false);
      } else {
        _audio?.stop(fade: cityThemeFadeOut);
      }
    } catch (e) {
      _log('Opening music not stopped: $e');
    }
    _music.release(after: handOver ? Duration.zero : cityThemeFadeOut);
    super.dispose();
  }

  /// The player's badge color: their chosen character's, else the palette color of their number.
  Color _colorOf(GamePlayer? player, ToyColors colors) {
    final number = player?.number ?? 0;
    final chosen = player?.character;
    final character = chosen == null ? null : ToyCharacter.of(chosen, number);
    return character?.colourIn(colors) ?? colors.player(number);
  }

  /// The colour slot (1 to 6) the player chose, or null when no character is chosen.
  int? _slotOf(GamePlayer? player) {
    final chosen = player?.character;
    return chosen == null ? null : ToyCharacter.of(chosen, player?.number ?? 0).colourSlot;
  }

  @override
  Widget build(BuildContext context) {
    final players = {for (final p in ref.watch(gamePlayersProvider)) p.id: p};
    final colors = ToyLookScope.of(context).colors;
    return OpeningScreen(
      plan: widget.plan,
      snapshot: widget.snapshot,
      glideFrom: widget.glideFrom,
      nexts: widget.nexts,
      skips: widget.skips,
      nameOf: (id) => NightText.playerName(players[id]?.nickname, players[id]?.number ?? 0),
      colorOf: (id) => _colorOf(players[id], colors),
      slotOf: (id) => _slotOf(players[id]),
    );
  }
}
