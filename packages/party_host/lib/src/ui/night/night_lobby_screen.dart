import 'dart:math';

import 'package:connection/connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:toy_look/toy_look.dart';

import '../../night/night_awards.dart';
import '../../night/night_pick_provider.dart';
import '../../night/night_settings.dart';
import '../../night/night_state.dart';
import '../../night/pick_night_awards.dart';
import '../../providers.dart';
import '../../text/night_lobby_text.dart';
import '../../text/night_setup_text.dart';
import '../../text/night_text.dart';
import '../games_screen.dart';
import '../host_button.dart';
import '../host_frame_screen.dart';
import '../lobby_music.dart';
import '../night_footer_buttons.dart';
import '../night_pick_open.dart';
import '../night_scoreboard_screen.dart';
import '../night_setup_screen.dart';
import '../night_start_code.dart';
import '../night_start_flow.dart';
import '../night_start_names.dart';
import 'night_lobby_tokens.dart';

/// The most players a City Rush night seats; Start is off above it.
const nightLobbyMaxPlayers = 8;

/// How much bigger than the start card's the join code stands on the lobby's map.
const _codeScale = 1.6;

/// The City Rush night's lobby (startseq slice 4a): the city map with a token on the Plaza for each player who joined,
/// the join code large on the map, the players' row, and three footer buttons: Other games, Settings and Start night.
/// Start night runs the same start as the night card's ([NightStartFlow]): the vote if the picker is Vote, the night's
/// start, the opening with Skip, then the first stop.
///
/// It is one body of the host's first route ([NightHomeRoute]), so Back here does what Back on the game list does.
class NightLobbyScreen extends ConsumerStatefulWidget {
  const NightLobbyScreen({super.key, this.seed});

  /// The seed the night's three awards are drawn from; a test fixes it. Null draws fresh ones.
  final int? seed;

  @override
  ConsumerState<NightLobbyScreen> createState() => _NightLobbyScreenState();
}

class _NightLobbyScreenState extends ConsumerState<NightLobbyScreen> with NightStartFlow<NightLobbyScreen> {
  late final List<NightAward> _awards = pickNightAwards(Random(widget.seed));

  @override
  NightLength get startLength => ref.read(nightSettingsProvider).length;

  @override
  List<NightAward> get startAwards => _awards;

  Future<Object?> _open(Widget screen) =>
      Navigator.of(context).push<Object?>(MaterialPageRoute<Object?>(builder: (_) => screen));

  /// Starts the night as the card's picked start does. When the host picks each game, the night's map opens and the
  /// host picks there; the card's two game buttons are not on the lobby.
  Future<void> _start() => startNight(
    () {
      if (ref.read(nightSettingsProvider).picker == NightPicker.host) return _open(const NightScoreboardScreen());
      final pick = ref.read(nightPickProvider.notifier).pickFor(1);
      return pick == null ? null : openNightPick(context, ref, pick);
    },
    gameOne: () => ref.read(nightSettingsProvider).picker == NightPicker.host
        ? null
        : ref.read(nightPickProvider.notifier).pickFor(1)?.variant.game,
  );

  @override
  Widget build(BuildContext context) {
    final players = ref.watch(gamePlayersProvider);
    final waiting = players.isEmpty;
    final canStart = !waiting && players.length <= nightLobbyMaxPlayers;
    final startLabel = waiting ? NightText.waitingForPlayer : NightSetupText.startTheNight;
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.of(context).maybePop()},
      child: HostFrameScreen(
        title: NightText.partyNight,
        body: LobbyHold(
          child: KeyedSubtree(
            key: const Key('nightLobby'),
            child: _LobbyBody(players: players),
          ),
        ),
        footer: [_footerButtons(context, startLabel: startLabel, canStart: canStart)],
      ),
    );
  }

  /// The three buttons as one group no wider than [nightFooterButtonsWidthPx], the room the footer keeps for them (the
  /// rest is the corner's). The two side buttons are the small kind without an icon. Each shares the room in step with
  /// its own width, so a group the room is too small for shrinks every label's room instead of overflowing.
  Widget _footerButtons(BuildContext context, {required String startLabel, required bool canStart}) {
    final otherWidth = _smallWidth(context, NightLobbyText.otherGames);
    final settingsWidth = _smallWidth(context, NightLobbyText.settings);
    final startWidth = nightFooterButtonWidthFor(context, startLabel);
    final wanted = otherWidth + settingsWidth + startWidth + 2 * nightFooterButtonGapPx;
    return SizedBox(
      width: min(wanted, nightFooterButtonsWidthPx),
      child: Row(
        children: [
          Expanded(
            flex: otherWidth.round(),
            child: HostButton(
              key: const Key('lobbyOtherGames'),
              label: NightLobbyText.otherGames,
              compact: true,
              onPressed: () => _open(const GamesScreen()),
            ),
          ),
          const SizedBox(width: nightFooterButtonGapPx),
          Expanded(
            flex: settingsWidth.round(),
            child: HostButton(
              key: const Key('lobbySettings'),
              label: NightLobbyText.settings,
              compact: true,
              onPressed: () => _open(const NightSetupScreen()),
            ),
          ),
          const SizedBox(width: nightFooterButtonGapPx),
          Expanded(
            flex: startWidth.round(),
            child: HostButton(
              key: const Key('lobbyStart'),
              label: startLabel,
              icon: Icons.play_arrow,
              autofocus: true,
              onPressed: canStart ? _start : null,
            ),
          ),
        ],
      ),
    );
  }
}

/// How wide a small footer button with no icon that says [label] is: the label measured at the small button's type (the
/// button type at the body's size), plus the button's padding either side and a pixel of slack, as the full
/// buttons are measured ([nightFooterButtonWidthFor]).
double _smallWidth(BuildContext context, String label) {
  final type = ToyLookScope.of(context).type;
  final style = DefaultTextStyle.of(context).style.merge(type.button.copyWith(fontSize: type.body.fontSize));
  final painter = TextPainter(
    text: TextSpan(text: label, style: style),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return (nightFooterButtonPaddingPx + width + nightFooterButtonSlackPx).ceilToDouble();
}

/// The map with the join code on it and the players' row under it.
class _LobbyBody extends StatelessWidget {
  const _LobbyBody({required this.players});

  final List<GamePlayer> players;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(child: LobbyMap(players: players)),
        Positioned(
          left: ToySizes.space8,
          top: ToySizes.space8,
          child: Transform.scale(scale: _codeScale, alignment: Alignment.topLeft, child: const NightStartCode()),
        ),
        if (players.isNotEmpty)
          Positioned(
            left: 0,
            right: 0,
            bottom: ToySizes.space8,
            child: Center(
              child: ToyCard(
                key: const Key('lobbyPlayers'),
                padding: const EdgeInsets.all(ToySizes.space8),
                child: NightStartNames(players: players),
              ),
            ),
          ),
      ],
    );
  }
}
