import 'dart:math';

import 'package:connection/connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:toy_look/toy_look.dart';

import '../../city/art/city_grid.dart' show cityRoadIds;
import '../../city/art/city_overlay_painter.dart' show cityPlazaTileIndex;
import '../../city/art/city_token_glide.dart';
import '../../night/city_night_provider.dart' show comingGameIsDay;
import '../../night/night_awards.dart';
import '../../night/night_pick_provider.dart';
import '../../night/night_settings.dart';
import '../../night/night_setup_options.dart';
import '../../night/night_state.dart';
import '../../night/pick_night_awards.dart';
import '../../night/variant.dart';
import '../../providers.dart';
import '../../text/night_lobby_text.dart';
import '../../text/night_setup_text.dart';
import '../../text/night_text.dart';
import '../games_screen.dart';
import '../host_button.dart';
import '../host_frame_screen.dart';
import '../lobby_music.dart';
import '../map_screen_provider.dart' show LobbyScreenMark;
import '../night_footer_buttons.dart';
import '../night_pick_open.dart';
import '../night_scoreboard_screen.dart';
import '../night_setup_screen.dart';
import '../night_start_code.dart';
import '../night_start_flow.dart';
import '../player_badge.dart';
import 'night_lobby_tokens.dart';

/// The most players a City Rush night seats; Start is off above it.
const nightLobbyMaxPlayers = 8;

/// How wide a player's badge is in the lobby's strip, and the most a name there takes, in frame px.
const _chipBadgePx = 28.0;
const _chipNameMaxPx = 120.0;

/// The ink of the lobby's title and the players' names on a night board: white, as they lie straight on the dark-navy map.
const _lobbyNightInk = Color(0xFFFFFFFF);

/// The same on a day board: the dark map ink, which keeps 4.5:1 on the sky and the grass.
const _lobbyDayInk = Color(0xFF120D2E);

Color _lobbyInkFor({required bool day}) => day ? _lobbyDayInk : _lobbyNightInk;

/// The join code in the lobby's strip is drawn at this many times the start card's pill (slice 4b fix: no QR, so the code
/// is the large thing on the lobby; it was 1.6 times before slice 4b).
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
  late final List<NightAward> _awards = pickNightAwards(
    Random(widget.seed),
    games: nightAwardGames(
      rallyPlayable: NightSetupOptions.gamesOn(
        ref.read(nightSettingsProvider),
        rallyOffered: ref.read(rallyOfferedProvider),
      ).contains(VariantGame.windUpRally),
    ),
  );

  @override
  NightLength get startLength => ref.read(nightSettingsProvider).length;

  @override
  List<NightAward> get startAwards => _awards;

  /// The Plaza spot of each player the map shows: seat i stands on road i's Plaza tile, as [cityDemoSnapshot] draws it.
  @override
  Map<String, CityTokenSpot> get startGlideFrom {
    final players = ref.read(gamePlayersProvider);
    return {
      for (var seat = 0; seat < min(players.length, cityRoadIds.length); seat++)
        players[seat].id: (roadId: cityRoadIds[seat], tile: cityPlazaTileIndex),
    };
  }

  Future<Object?> _open(Widget screen) =>
      Navigator.of(context).push<Object?>(MaterialPageRoute<Object?>(builder: (_) => screen));

  /// Opens [screen] through the toy wipe, for Other games and Settings.
  Future<Object?> _openWipe(Widget screen) =>
      Navigator.of(context).push<Object?>(ToyWipeRoute<Object?>(builder: (_) => screen));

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
    // No night exists yet: the coming game is game 0, by the rule the night will start with.
    final day = comingGameIsDay(ref);
    final ink = _lobbyInkFor(day: day);
    return LobbyScreenMark(
      child: CallbackShortcuts(
        bindings: {const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.of(context).maybePop()},
        child: HostFrameScreen(
          title: NightText.partyNight,
          headerInk: ink,
          // The map fills the whole screen behind the header, the strip and the footer; the board is fitted to the room
          // between the strip and the footer.
          background: LobbyMap(
            key: const Key('lobbyMapArea'),
            players: players,
            daylight: day,
            keepClear: const EdgeInsets.only(
              top: hostFrameHeaderHeightPx + lobbyStripPx,
              bottom: hostFrameFooterHeightPx,
            ),
          ),
          body: LobbyHold(
            child: KeyedSubtree(
              key: const Key('nightLobby'),
              child: _LobbyBody(players: players, ink: ink),
            ),
          ),
          // Measured from inside the footer, so the labels are sized in the footer's own text style (its letter spacing
          // is not the screen's).
          footer: [
            Builder(
              builder: (footerContext) => _footerButtons(footerContext, startLabel: startLabel, canStart: canStart),
            ),
          ],
        ),
      ),
    );
  }

  /// The three buttons as one group no wider than [nightFooterButtonsWidthPx], the room the footer keeps for them (the
  /// rest is the corner's). The two side buttons are the small kind without an icon and keep their measured width. The
  /// start button takes the room that is left; only when that is less than its own width is it scaled down whole (the
  /// label with it, so it is drawn whole rather than ellipsized).
  Widget _footerButtons(BuildContext context, {required String startLabel, required bool canStart}) {
    final otherWidth = _smallWidth(context, NightLobbyText.otherGames);
    final settingsWidth = _smallWidth(context, NightLobbyText.settings);
    final startWidth = nightFooterButtonWidthFor(context, startLabel);
    final wanted = otherWidth + settingsWidth + startWidth + 2 * nightFooterButtonGapPx;
    return SizedBox(
      width: min(wanted, nightFooterButtonsWidthPx),
      child: Row(
        children: [
          SizedBox(
            width: otherWidth,
            child: HostButton(
              key: const Key('lobbyOtherGames'),
              label: NightLobbyText.otherGames,
              compact: true,
              onPressed: () => _openWipe(const GamesScreen()),
            ),
          ),
          const SizedBox(width: nightFooterButtonGapPx),
          SizedBox(
            width: settingsWidth,
            child: HostButton(
              key: const Key('lobbySettings'),
              label: NightLobbyText.settings,
              compact: true,
              onPressed: () => _openWipe(const NightSetupScreen()),
            ),
          ),
          const SizedBox(width: nightFooterButtonGapPx),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(
                width: startWidth,
                child: HostButton(
                  key: const Key('lobbyStart'),
                  label: startLabel,
                  icon: Icons.play_arrow,
                  autofocus: true,
                  onPressed: canStart ? _start : null,
                ),
              ),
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

/// The room the strip with the join code and the chips keeps under the header, in frame px: the map's board is fitted
/// below it. The strip is one row of the code card and a wrapping row of chips.
const lobbyStripPx = 120.0;

/// The lobby's body: one slim strip on top with the join code and the players' chips, over the map that fills the
/// screen behind (the screen's `background`). The board is fitted below the strip and above the footer, so no road or the
/// Plaza is ever covered.
class _LobbyBody extends StatelessWidget {
  const _LobbyBody({required this.players, required this.ink});

  final List<GamePlayer> players;

  /// The ink of the names, by the board's time of day.
  final Color ink;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(ToySizes.space8, ToySizes.space8, ToySizes.space8, ToySizes.space4),
          child: Row(
            children: [
              const NightStartCode(scale: _codeScale),
              const SizedBox(width: ToySizes.space12),
              Expanded(
                child: KeyedSubtree(
                  key: const Key('lobbyPlayers'),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      // Badges only when the name chips would not fit on one line in the room the row has.
                      final badgesOnly = !_chipsFitOneLine(context, players, constraints.maxWidth);
                      return Wrap(
                        spacing: ToySizes.space12,
                        runSpacing: ToySizes.space4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          for (final player in players) _PlayerChip(player: player, ink: ink, badgeOnly: badgesOnly),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
        const Spacer(),
      ],
    );
  }
}

/// Whether every player's name chip (badge, gap and the name, at most [_chipNameMaxPx] wide) fits on one line of [width]
/// with the row's spacing between them.
bool _chipsFitOneLine(BuildContext context, List<GamePlayer> players, double width) {
  var total = ToySizes.space12 * (players.length - 1);
  for (final player in players) {
    total +=
        _chipBadgePx +
        ToySizes.space4 +
        min(lobbyNameWidth(context, NightText.playerName(player.nickname, player.number)), _chipNameMaxPx);
  }
  return total <= width;
}

/// How wide [name] is as a chip's Text draws it before its cap: the name style merged over the ambient text style (as
/// Text merges it) at the screen's text scale.
@visibleForTesting
double lobbyNameWidth(BuildContext context, String name) {
  final style = DefaultTextStyle.of(context).style.merge(ToyType.frame.body.copyWith(color: _lobbyNightInk));
  final painter = TextPainter(
    text: TextSpan(text: name, style: style),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}

/// One joined player in the strip: a small badge and the short name, or, when [badgeOnly], the badge alone with the name
/// kept for accessibility.
class _PlayerChip extends StatelessWidget {
  const _PlayerChip({required this.player, required this.ink, this.badgeOnly = false});

  final GamePlayer player;
  final Color ink;
  final bool badgeOnly;

  @override
  Widget build(BuildContext context) {
    if (badgeOnly) {
      return Semantics(
        label: NightText.playerName(player.nickname, player.number),
        excludeSemantics: true,
        child: PlayerBadge(number: player.number, size: _chipBadgePx, character: player.character),
      );
    }
    final style = ToyType.frame.body.copyWith(color: ink);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        PlayerBadge(number: player.number, size: _chipBadgePx, character: player.character),
        const SizedBox(width: ToySizes.space4),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _chipNameMaxPx),
          child: Text(
            NightText.playerName(player.nickname, player.number),
            style: style,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
