import 'dart:math';

import 'package:connection/connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:protocol/protocol.dart';
import 'package:toy_look/toy_look.dart';

import '../night/city_night_provider.dart';
import '../night/night_awards.dart';
import '../night/night_pick_provider.dart';
import '../night/night_settings.dart';
import '../night/night_setup_options.dart';
import '../night/night_state.dart';
import '../night/party_night.dart';
import '../night/pick_night_awards.dart';
import '../night/variant.dart';
import '../providers.dart';
import '../text/night_setup_text.dart';
import '../text/night_text.dart';
import 'award_tile.dart';
import 'city_rush_length.dart';
import 'games_screen.dart';
import 'host_button.dart';
import 'host_frame_screen.dart';
import 'lobby_music.dart';
import 'night_footer_buttons.dart';
import 'night_pick_open.dart';
import 'night_setup_screen.dart';
import 'night_start_code.dart';
import 'night_start_flow.dart';
import 'night_start_names.dart';
import 'night_widgets.dart';
import 'round_segment.dart';
import 'variant_round.dart';

/// The night's start card (design section 4, as the frame draws it since M16
/// phonehost2 S3): how many rounds the night plays (3, or 5) in the header's
/// segment, the three awards drawn for it as one row of tiles, the cat's line
/// when Chaos isn't off, the players who joined, and the two footer buttons
/// that pick round 1.
///
/// The night starts on the first game's press and the round follows: Shape Race
/// goes through its puzzle pick as it does outside a night (design section 2
/// N6), and its join screen when two or more players are in, so the teams may
/// change there; a night's one player starts the round on its own board (B-002).
class NightStartScreen extends ConsumerStatefulWidget {
  const NightStartScreen({super.key, this.seed});

  /// The seed the three awards are drawn from: a test fixes it to know the
  /// card's draw (design section 4). A night opened from the picker leaves it
  /// null, so its awards are fresh.
  final int? seed;

  @override
  ConsumerState<NightStartScreen> createState() => _NightStartScreenState();
}

class _NightStartScreenState extends ConsumerState<NightStartScreen> with NightStartFlow<NightStartScreen> {
  /// The night's randomness, made once at the edge like a round's (S8): the
  /// three awards come from it, and a test can fix them by fixing the seed.
  late final _random = Random(widget.seed);

  /// The three awards the card names, drawn by the rule the map lobby shares ([pickNightAwards]).
  late final List<NightAward> _awards = pickNightAwards(
    _random,
    games: nightAwardGames(
      rallyPlayable: NightSetupOptions.gamesOn(
        ref.read(nightSettingsProvider),
        rallyOffered: ref.read(rallyOfferedProvider),
      ).contains(VariantGame.windUpRally),
    ),
  );

  /// The length the night starts with: the saved setting's, which the header's segment and the setup screen write.
  /// [initState] sets it from the saved setting before the first build; the default here is only its placeholder.
  NightLength _length = NightLength.three;

  @override
  NightLength get startLength => _length;

  @override
  List<NightAward> get startAwards => _awards;

  /// Writes a line to the host's log: counts only, no names and no codes.
  void _log(String line) => ref.read(logProvider).sink('host')(line);

  @override
  void initState() {
    super.initState();
    _length = ref.read(nightSettingsProvider).length;
    _log('Start card: roster ${ref.read(gamePlayersProvider).length}');
  }

  /// The night under way, if there is one: a night with a recorded round, whose
  /// own length and awards stand, so the card never names a draw the night
  /// isn't playing for (M14 r5 12; a night left before round 1 is dropped, B-032).
  NightState? get _running => ref.read(partyNightProvider);

  void _pick(NightLength length) {
    if (_running != null) return;
    setState(() => _length = length);
    final notifier = ref.read(nightSettingsProvider.notifier);
    notifier.update(ref.read(nightSettingsProvider).copyWith(length: length));
  }

  /// Opens the setup screen; the length it leaves is the card's when it comes back.
  Future<void> _openSetup() async {
    await _open(const NightSetupScreen());
    if (mounted) setState(() => _length = ref.read(nightSettingsProvider).length);
  }

  /// The length the header's segment was picked with: the chip's value is the
  /// night's own rounds ([NightLength.rounds]), so the segment and the night
  /// cannot name two different counts.
  void _pickRounds(int rounds) => _pick(NightLength.values.firstWhere((length) => length.rounds == rounds));

  /// What a chip says, in the night's own words for its length.
  static String _roundsLabel(NightLength length) => switch (length) {
    NightLength.three => NightText.threeRounds,
    NightLength.five => NightText.fiveRounds,
  };

  /// Starts the night and its first round's Shape Race.
  Future<void> _start() => startNight(() => _openNight(const ShapeRaceScreen()), gameOne: () => VariantGame.shapeRace);

  /// Starts the night and its first round, the Bumper Round: the Arena's
  /// waiting card follows, with one player or more (design section 2 N6, M14
  /// bugs B-020), as Shape Race's join screen does for two or more.
  Future<void> _startBumperRound() => startNight(
    () => _openNight(openVariantRound(VariantGame.bumperRound, settings: ref.read(nightSettingsProvider))),
    gameOne: () => VariantGame.bumperRound,
  );

  /// Starts the night and opens round 1 as the night's picker picked it (the director, the Shuffle or the Playlist);
  /// nothing opens when the pool has no game to pick.
  Future<void> _startPicked() => startNight(
    () {
      final pick = ref.read(nightPickProvider.notifier).pickFor(1);
      return pick == null ? null : openNightPick(context, ref, pick, wipe: true);
    },
    // Game 1 as the picker has it by now (the pick is kept for round 1); null when the picker names none.
    gameOne: () => ref.read(nightPickProvider.notifier).pickFor(1)?.variant.game,
  );

  /// Opens the setup screen on a plain page route.
  Future<Object?> _open(Widget screen) =>
      Navigator.of(context).push<Object?>(MaterialPageRoute<Object?>(builder: (_) => screen));

  /// Opens the night from the card through the toy wipe.
  Future<Object?> _openNight(Widget screen) =>
      Navigator.of(context).push<Object?>(ToyWipeRoute<Object?>(builder: (_) => screen));

  /// The phones in the night that do not list [Capability.choices]: old apps, which
  /// play the rounds with simple buttons (M17 y0e). The host's own player has no
  /// phone to be old, so it is not listed.
  static Set<String> _oldAppIds(List<ControllerInfo> controllers) => {
    for (final controller in controllers)
      if (!controller.isLocal && !controller.supports(Capability.choices)) controller.controllerId,
  };

  @override
  Widget build(BuildContext context) {
    final catVisits = NightChaos.catVisitsTonight(ref.watch(puzzleSettingsProvider));
    final running = ref.watch(partyNightProvider);
    // No seat yet: the start buttons wait, and go live when the first player joins (the provider rebuilds this).
    final players = ref.watch(gamePlayersProvider);
    final length = running?.length ?? _length;
    final isPicked = ref.watch(nightSettingsProvider.select((settings) => settings.picker)) != NightPicker.host;
    // A City Rush night, saved or on the city stop, has five games fixed, so the header names them
    // instead of the chips.
    final cityRush =
        ref.watch(cityNightProvider) != null ||
        ref.watch(nightSettingsProvider.select((settings) => settings.cityRush));
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.of(context).maybePop()},
      child: HostFrameScreen(
        title: NightText.partyNight,
        // The code pill stands right after the title (picture S1); the header ends the chips before the phone's corner
        // buttons (topbar1).
        afterTitle: const NightStartCode(),
        trailing: cityRush
            ? const CityRushLength()
            : RoundSegment(
                value: length.rounds,
                // A night already under way keeps its length, so its chips show the
                // night's count but pick nothing (M14 r5 12).
                onChanged: running == null ? _pickRounds : null,
                options: [
                  for (final option in NightLength.values)
                    RoundOption(value: option.rounds, label: _roundsLabel(option)),
                ],
              ),
        body: LobbyHold(
          child: _StartColumn(
            awards: running?.awards ?? _awards,
            catVisits: catVisits,
            players: players,
            oldAppIds: _oldAppIds(ref.watch(hostStateProvider).host.controllers),
            onSetup: _openSetup,
          ),
        ),
        footer: [
          if (isPicked)
            NightStartPickedButton(onPressed: _startPicked, waiting: players.isEmpty)
          else
            NightFooterButtons(
              onShapeRace: _start,
              onBumperRound: nightBumperRoundReady ? _startBumperRound : null,
              autofocus: true,
              waiting: players.isEmpty,
            ),
        ],
      ),
    );
  }
}

/// The start card's lines in one column (design section 4, as the frame draws
/// it), with the pick-round line pushed to the body's bottom end: the three
/// awards as one row of equal tiles, the cat's line when Chaos isn't off, the
/// players who joined (one line up to four, two rows of three after that), and
/// the line naming the round the buttons pick.
///
/// The column fills the body and never scrolls (DESIGN section 1, rule 6): the
/// frame's body has room for it at every size (392 px at the shortest, against
/// 286 px of content at 4 and 6 players), and a screen that did not fit would
/// be redesigned rather than scrolled.
class _StartColumn extends ConsumerWidget {
  const _StartColumn({
    required this.awards,
    required this.catVisits,
    required this.players,
    required this.oldAppIds,
    required this.onSetup,
  });

  /// Opens the setup screen.
  final VoidCallback onSetup;

  /// The three awards the night plays for.
  final List<NightAward> awards;

  /// Whether the cat may visit tonight, so the card says so (design section 4:
  /// only while the host's Chaos setting isn't off).
  final bool catVisits;

  /// The players the host has joined, in their numbers' order.
  final List<GamePlayer> players;

  /// The ids of the players whose phones are old apps (M17 y0e).
  final Set<String> oldAppIds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = ToyLookScope.of(context).colors;
    final text = ToyType.frame.body.copyWith(color: colors.onBackground);
    // Whether the night picks its games, so the bottom line says so instead of naming the round the buttons pick.
    final isPicked = ref.watch(nightSettingsProvider.select((settings) => settings.picker != NightPicker.host));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(NightText.awardsTitle, style: text),
        const SizedBox(height: ToySizes.space12),
        _AwardsRow(awards: awards),
        if (catVisits) ...[const SizedBox(height: ToySizes.space16), _CatLine(style: text)],
        if (players.isNotEmpty) ...[
          const SizedBox(height: ToySizes.space16),
          NightStartNames(players: players, oldAppIds: oldAppIds),
        ],
        const Spacer(),
        Row(
          children: [
            Expanded(child: Text(isPicked ? NightSetupText.gamesPickedForYou : NightText.pickRound(1), style: text)),
            SizedBox(
              width: nightFooterButtonWidthFor(context, NightSetupText.setUp),
              child: HostButton(
                key: const Key('nightSetup'),
                label: NightSetupText.setUp,
                compact: true,
                onPressed: onSetup,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// The night's three awards as one row of equal tiles: the frame's width shared
/// out evenly, so no award reads as the bigger one (DESIGN section 1, rule 4).
class _AwardsRow extends StatelessWidget {
  const _AwardsRow({required this.awards});

  final List<NightAward> awards;

  @override
  Widget build(BuildContext context) {
    final colors = ToyLookScope.of(context).colors;
    return Row(
      children: [
        for (final (i, award) in awards.indexed) ...[
          if (i > 0) const SizedBox(width: awardTileGapPx),
          Expanded(
            child: AwardTile(award: award, colour: colors.player(i + 1)),
          ),
        ],
      ],
    );
  }
}

/// The cat's line, shown while the host's Chaos setting is on.
class _CatLine extends StatelessWidget {
  const _CatLine({required this.style});

  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return Row(
      children: [
        NightDisc(colour: look.colors.player(5), icon: Icons.pets, size: awardTileDiscPx),
        const SizedBox(width: ToySizes.space12),
        Flexible(child: Text(NightText.catLine, style: style)),
      ],
    );
  }
}
