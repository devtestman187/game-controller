import 'dart:math';

import 'package:connection/connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:protocol/protocol.dart';
import 'package:toy_look/toy_look.dart';

import '../abandon_signal.dart';
import '../night/city_night_provider.dart';
import '../night/night_awards.dart';
import '../night/night_flow_provider.dart';
import '../night/night_pick_provider.dart';
import '../night/night_settings.dart';
import '../night/night_state.dart';
import '../night/party_night.dart';
import '../providers.dart';
import '../text/night_setup_text.dart';
import '../text/night_text.dart';
import 'award_tile.dart';
import 'game_screen.dart';
import 'games_screen.dart';
import 'host_button.dart';
import 'host_frame_screen.dart';
import 'lobby_music.dart';
import 'night_footer_buttons.dart';
import 'night_pick_open.dart';
import 'night_setup_screen.dart';
import 'night_start_names.dart';
import 'night_vote_screen.dart';
import 'night_widgets.dart';
import 'round_segment.dart';
import 'route_handoff.dart';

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

class _NightStartScreenState extends ConsumerState<NightStartScreen> {
  /// The night's randomness, made once at the edge like a round's (S8): the
  /// three awards come from it, and a test can fix them by fixing the seed.
  late final _random = Random(widget.seed);

  /// The games tonight may play: Shape Race always, and the Bumper Round while
  /// the Arena can host one. The awards are drawn from these alone, so the
  /// card never names an award the night can't win (M14 f1, r5 finding 3).
  static const _games = {NightAwardGame.puzzle, if (nightBumperRoundReady) NightAwardGame.bumper};
  late final List<NightAward> _awards = drawAwards(_random, games: _games);

  /// The length the night starts with: the saved setting's, which the header's segment and the setup screen write.
  /// [initState] sets it from the saved setting before the first build; the default here is only its placeholder.
  NightLength _length = NightLength.three;

  /// Whether a start is running: set at its entry and cleared when it ends, however it ends.
  bool _isStarting = false;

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
  Future<void> _start() => _startNight(() => _open(const ShapeRaceScreen()));

  /// Starts the night and its first round, the Bumper Round: the Arena's
  /// waiting card follows, with one player or more (design section 2 N6, M14
  /// bugs B-020), as Shape Race's join screen does for two or more.
  Future<void> _startBumperRound() => _startNight(() => _open(const GameScreen()));

  /// Starts the night and opens round 1 as the night's picker picked it (the director, the Shuffle or the Playlist);
  /// nothing opens when the pool has no game to pick.
  Future<void> _startPicked() => _startNight(() {
    final pick = ref.read(nightPickProvider.notifier).pickFor(1);
    return pick == null ? null : openNightPick(context, ref, pick);
  });

  /// Starts the night and runs [openFirst], which opens its round 1 and returns that route's future, or null when
  /// nothing opens. A host who comes back to this card with no round recorded has left the night unplayed, so it is
  /// dropped and the chips pick again (B-032), unless the host's long absence abandoned the first game (the abandon
  /// signal fired while it ran): then the night stays on this card; a night with a recorded round
  /// keeps its length as it always did (M14 r5 12). A route that replaces itself (the join screen's Start) hands its
  /// successor on, which [followRoute] waits for, so only the last route's pop counts as leaving. With the vote as
  /// picker the phones vote for round 1 first, and a Back there starts no night.
  ///
  /// A second press while the first start runs does nothing ([_isStarting]); every way out releases it.
  Future<void> _startNight(Future<Object?>? Function() openFirst) async {
    if (_isStarting) return;
    _isStarting = true;
    try {
      if (ref.read(nightSettingsProvider).picker == NightPicker.vote) {
        final voted = await Navigator.of(context)
            .push<bool>(MaterialPageRoute(builder: (_) => const NightVoteScreen()));
        if (voted != true || !mounted) return;
      }
      final night = ref.read(partyNightProvider.notifier);
      night.start(length: _length, awards: _awards);
      _log(
        'Start the night: roster ${ref.read(gamePlayersProvider).length}, '
        'city created ${ref.read(cityNightProvider) == null ? 'no' : 'yes'}',
      );
      ref.read(nightFlowControllerProvider)?.startNow();
      final route = openFirst();
      var abandoned = false;
      void onAbandon() => abandoned = true;
      final signal = ref.read(hostAbandonProvider);
      Object? result;
      try {
        if (route != null) {
          signal.addListener(onAbandon);
          result = await followRoute(route);
        }
      } finally {
        signal.removeListener(onAbandon);
      }
      if (result == null && !abandoned) night.dropIfUnplayed();
    } finally {
      _isStarting = false;
    }
  }

  Future<Object?> _open(Widget screen) =>
      Navigator.of(context).push<Object?>(MaterialPageRoute<Object?>(builder: (_) => screen));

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
        trailing: cityRush
            ? const _CityRushLength()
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

/// The header's length for a City Rush night: a non-interactive pill that says the five games, since the length
/// is no choice (flow4a must-have 2).
class _CityRushLength extends StatelessWidget {
  const _CityRushLength();

  @override
  Widget build(BuildContext context) => ToyPill(
    key: const Key('nightCityRushLength'),
    label: NightText.cityRushGames,
    fill: ToyLookScope.of(context).colors.focus,
  );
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
