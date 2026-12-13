import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:puzzle_game/puzzle_game.dart';
import 'package:toy_look/toy_look.dart';

import '../night/city_night_provider.dart';
import '../night/night_seats.dart';
import '../night/night_settings.dart';
import '../night/party_night.dart';
import '../night/variant.dart';
import '../providers.dart';
import '../text/host_text.dart';
import '../text/night_text.dart';
import '../text/record_text.dart';
import 'best_times_screen.dart';
import 'game_picture.dart';
import 'host_button.dart';
import 'host_card_button.dart';
import 'host_card_focus.dart';
import 'host_frame.dart';
import 'host_frame_screen.dart';
import 'host_screen.dart';
import 'join_screen.dart';
import 'lobby_music.dart';
import 'night_scoreboard_screen.dart';
import 'night_start_screen.dart';
import 'puzzle_choice.dart';
import 'puzzle_screen.dart';
import 'puzzle_settings_screen.dart';
import 'shop_demo_screen.dart';
import 'solo_skip.dart';
import 'variant_round.dart';

part 'games_screen_widgets.dart';

/// The game picker's route name: Quit in the pause menu comes back here.
const gamesRouteName = '/games';

/// The night's start card route name: an abandoned first game comes back to it (hostaway1).
const nightStartRouteName = '/night-start';

/// The game picker (PRD v2 T11), drawn in the host's frame since M16 phonehost2
/// S8p (DESIGN section 1, rules 4-6): Shape Race (the puzzle), the Arena and
/// the party night as three cards across the stage, the puzzle's playtest line
/// under them, and the playtest settings as the footer's button. Works with
/// the remote.
///
/// Each game is a card with a drawn picture, its title and a line (M13 3b,
/// mock-up `game-picker`). The cards are the screen's way on and stay in the
/// body: rule 5 asks way-on buttons to live in the footer, and a picker's
/// choice is its content, so the footer keeps the one other way on.
class GamesScreen extends ConsumerWidget {
  const GamesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watching the night keeps it listening to the roster while the picker is
    // on screen, so a player who leaves then keeps their row.
    final night = ref.watch(partyNightProvider);
    // A touch-first host shows no focus look, so its picker keeps Shape Race's
    // focus as it always had it (the owner's joined-phone case, m12 bug 1107f).
    final touchFirst = ref.watch(hostTouchFirstProvider);
    // A City Rush night of 5 or more players whose levels are all Easy plays no Shape Race: its tile is hidden, not
    // greyed, and the night's card takes the focus it would have had.
    final city = ref.watch(cityNightProvider);
    final settings = ref.watch(nightSettingsProvider);
    final showShapeRace = nightOffersShapeRace(
      cityRush: city != null,
      rosterSize: city?.playerIds.length ?? 0,
      min: settings.difficultyMin,
      max: settings.difficultyMax,
    );
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.of(context).maybePop()},
      child: HostFrameScreen(
        title: HostText.playTitle,
        body: LobbyHold(
          child: _PickerBody(
            showShapeRace: showShapeRace,
            autofocusShapeRace: touchFirst && showShapeRace,
            autofocusNight: !touchFirst || !showShapeRace,
            actions: _PickerActions(
              onShapeRace: () => _open(context, const ShapeRaceScreen()),
              onArena: () => _open(context, openVariantRound(VariantGame.bumperRound)),
              onShop: () => _open(context, const ShopDemoScreen()),
              onNight: () => night != null && night.round > 0
                  ? _open(context, const NightScoreboardScreen())
                  : _open(context, const NightStartScreen(), name: nightStartRouteName),
            ),
          ),
        ),
        footer: [
          HostButton(
            key: const Key('openPuzzleSettings'),
            label: HostText.puzzleSettings,
            icon: Icons.tune,
            onPressed: () => _open(context, const PuzzleSettingsScreen()),
          ),
        ],
      ),
    );
  }
}

void _open(BuildContext context, Widget screen, {String? name}) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    settings: RouteSettings(name: name),
    builder: (_) => screen,
  ),
);

/// Shape Race: pick a level and a puzzle, or a random one of the level.
class ShapeRaceScreen extends ConsumerWidget {
  const ShapeRaceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final library = ref.watch(puzzleLibraryProvider);
    // The first level with a puzzle takes the focus as the list opens, so a
    // library without an Easy puzzle still starts on a card.
    final offered = switch (library) {
      AsyncData(:final value) => value,
      _ => null,
    };
    // A City Rush night of 5 or more players offers no Easy (hidden, not greyed): its Shape Races seat everyone.
    final city = ref.watch(cityNightProvider);
    bool allowed(Level level) =>
        nightAllowsShapeLevel(cityRush: city != null, rosterSize: city?.playerIds.length ?? 0, level: level);
    final firstLevel = offered == null
        ? null
        : Level.values.where((level) => allowed(level) && offered.ofLevel(level).isNotEmpty).firstOrNull;
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.of(context).maybePop()},
      child: HostScreen(
        title: HostText.shapeRace,
        body: SafeArea(
          child: switch (library) {
            AsyncData(:final value) => ListView(
              padding: hostMenuPadding(ref.watch(hostBarHeightProvider)),
              children: [
                for (final level in Level.values)
                  if (allowed(level))
                    if (value.ofLevel(level) case final puzzles when puzzles.isNotEmpty) ...[
                      _LevelCard(
                        level: level,
                        puzzles: puzzles,
                        autofocus: level == firstLevel,
                        onPlay: (choice) => openShapeRacePuzzle(context, ref, choice),
                      ),
                      const SizedBox(height: ToySizes.space24),
                    ],
                // The board of kept times lives here, a press off the puzzles
                // it belongs to (M14 f1, r5 finding 4; T15).
                Align(
                  alignment: Alignment.centerLeft,
                  child: HostButton(
                    key: const Key('openBestTimes'),
                    label: RecordText.bestTimesTitle,
                    icon: Icons.emoji_events,
                    onPressed: () => _open(context, const BestTimesScreen()),
                  ),
                ),
              ],
            ),
            AsyncError(:final error) => Center(child: Text(HostText.puzzlesFailed('$error'))),
            _ => const Center(child: CircularProgressIndicator()),
          },
        ),
      ),
    );
  }
}

/// Players join and pick sides first (M11), unless a night's only player is
/// alone: then the round starts on a solo board (B-002). A phone that joins
/// during that round waits for the next one, which gets the join screen again.
/// With [wipe] the screen opens through the toy wipe instead of the plain fade.
Future<Object?> openShapeRacePuzzle(BuildContext context, WidgetRef ref, PuzzleChoice choice, {bool wipe = false}) {
  // The join screen's own-player rule: the host device's player counts only
  // when the host plays on this device.
  final own = ref.read(hostServiceProvider).shareView ? null : ref.read(ownPlayerIdProvider);
  final players = [
    for (final p in ref.read(gamePlayersProvider))
      if (!p.away && p.id != own) p,
  ];
  // A City Rush night seats its roster frozen at night.start (never the live phones), half a side each at 5 to 8.
  final city = ref.read(cityNightProvider);
  final seats = city == null
      ? null
      : nightSeatsPerSide(cityRush: true, rosterSize: city.playerIds.length, level: choice.level);
  final picked = seats == null
      ? choice
      : PuzzleChoice(level: choice.level, puzzleId: choice.puzzleId, seatsPerSide: seats);
  final solo = skipsLobby(inNight: ref.read(partyNightProvider) != null, players: players.length);
  final screen = solo
      ? PuzzleScreen(choice: picked, teams: {players.single.id: PuzzleSide.left})
      : JoinScreen(choice: picked);
  final navigator = Navigator.of(context);
  return wipe
      ? navigator.push<Object?>(ToyWipeRoute<Object?>(builder: (_) => screen))
      : navigator.push<Object?>(MaterialPageRoute<Object?>(builder: (_) => screen));
}
