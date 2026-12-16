import 'package:connection/connection.dart' show GamePlayer, LogSink;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:game_kit/game_kit.dart';
import 'package:rally_game/rally_game.dart';
import 'package:toy_look/toy_look.dart';

import '../abandon_signal.dart';
import '../controls.dart';
import '../night/night_flow_provider.dart';
import '../night/party_night.dart';
import '../night/round_results.dart';
import '../providers.dart';
import '../race_bar_opacity.dart';
import '../rally_art_provider.dart' show RallyArtScopeRoot, RallyClayScopeRoot;
import '../text/arena_text.dart';
import '../text/host_text.dart';
import '../text/night_text.dart';
import 'game_screen_shell.dart';
import 'host_button.dart';
import 'host_frame_screen.dart';
import 'lobby_music.dart';
import 'night_reveal_screen.dart';
import 'night_scoreboard_screen.dart';
import 'pause_menu.dart';
import 'puzzle_pad_scale.dart';
import 'rally_detail_governor.dart';
import 'score_row.dart';
import 'winner_banner.dart';

/// The name the rally goes by on its screens: the proposal's own.
const rallyGameName = 'Wind-Up Rally';

/// Wind-Up Rally on the host's screen, modeled on the Arena's [GameScreen] and kept apart from it. A round has three
/// stages, one owner each: the waiting card (the game's name, who is in, Start), the race ([RallyHostView], a new one
/// per round), and the results card. A night's Next and End night hand the round on as the Arena's do.
///
/// [laps], [help] and [timerScale] come from the night's settings ([openVariantRound]); the race runs the humans that
/// are joined when Start is pressed.
class RallyGameScreen extends ConsumerStatefulWidget {
  const RallyGameScreen({
    super.key,
    this.laps = 5,
    this.help = SteeringHelp.light,
    this.drift = DriftTiming.normal,
    this.timerScale = 1.0,
    this.speed = 1.0,
    this.carSize = 1.0,
  });

  /// Laps to run: 3, 4 or 5.
  final int laps;

  /// How much the steering helps.
  final SteeringHelp help;

  /// How soon drifts start and reach tier 1.
  final DriftTiming drift;

  /// The night's timer scale, which stretches the race's hard stop.
  final double timerScale;

  /// How fast the cars drive: 1.0 is the usual pace (the night's Car speed).
  final double speed;

  /// How big the cars are: 1.0 is the usual size (the night's Car size).
  final double carSize;

  @override
  ConsumerState<RallyGameScreen> createState() => _RallyGameScreenState();
}

enum _Stage { waiting, playing, results }

class _RallyGameScreenState extends ConsumerState<RallyGameScreen> {
  late final LogSink _log;
  late final HostMusic _music;
  final _firstButton = FocusNode(debugLabel: 'rallyFirstButton');
  final _screenFocus = FocusNode(debugLabel: 'rallyScreen');

  _Stage _stage = _Stage.waiting;

  /// The race's number: a new one is a new [RallyHostView], so no race carries memory into the next.
  int _race = 0;

  /// The humans of this race, in join order, fixed when Start is pressed.
  List<GamePlayer> _racers = const [];

  /// The night's round number, read when the race starts (it is part of the race's seed).
  int _round = 0;

  RoundResult? _result;

  @override
  void initState() {
    super.initState();
    _log = ref.read(logProvider).sink('host');
    _music = ref.read(lobbyMusicProvider)..roundScreenOpened(this, arena: true, waiting: true);
  }

  @override
  void dispose() {
    _music.roundScreenClosed(this);
    _firstButton.dispose();
    _screenFocus.dispose();
    super.dispose();
  }

  void _takeFocus(FocusNode node) => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) node.requestFocus();
  });

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.escape) {
      Navigator.of(context).maybePop();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  /// Start: the race begins with everyone joined now.
  void _start() {
    final night = ref.read(partyNightProvider);
    _racers = [...ref.read(gamePlayersProvider)];
    _round = nightRoundNumbers(night)?.round ?? 0;
    _log('Round started: $rallyGameName, ${widget.laps} laps');
    setState(() {
      _stage = _Stage.playing;
      _result = null;
      _race++;
    });
    _music.roundScreenOpened(this, arena: true);
    _takeFocus(_screenFocus);
  }

  void _finished(RoundResult result) {
    if (!mounted || _stage != _Stage.playing) return;
    setState(() {
      _stage = _Stage.results;
      _result = result;
    });
    ref
        .read(gameHostProvider)
        .showResults(
          viewResultsFor(result: result, night: ref.read(partyNightProvider), players: ref.read(gamePlayersProvider)),
        );
    _music.roundEnded(this);
    _log('Round ended: $rallyGameName');
    _takeFocus(_firstButton);
  }

  void _clocked(int timeLeftMs) => _music.roundScreenClock(this, timeLeftMs: timeLeftMs, warningS: 0);

  /// Play again: another race, from the top.
  void _again() {
    _log('Results: ${HostText.playAgain}');
    _start();
  }

  /// A night's Next: the round is recorded and the scoreboard follows, or the awards' reveal after the last round.
  void _next() {
    final result = _result;
    if (result == null) return;
    _log('Results: ${NightText.next}');
    final controller = ref.read(nightFlowControllerProvider);
    controller?.roundEnded();
    controller?.next();
    ref.read(partyNightProvider.notifier).recordRound(result);
    final over = ref.read(partyNightProvider)?.isOver ?? false;
    _showAfterNight(over ? const NightRevealScreen() : const NightScoreboardScreen());
  }

  /// A night's End night: the round just played is recorded and the night ends on it.
  void _endNight() {
    final result = _result;
    if (result == null) return;
    _log('Results: ${NightText.endNightNow}');
    ref.read(partyNightProvider.notifier).endNow(result);
    _showAfterNight(const NightRevealScreen());
  }

  void _showAfterNight(Widget screen) =>
      Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute<void>(builder: (_) => screen), isGamePickerRoute);

  /// Back on the results: a night records the round as Next does, otherwise the game picker.
  void _leave(bool didPop) {
    if (didPop || _stage != _Stage.results) return;
    if (ref.read(partyNightProvider) != null) return _next();
    _log('Results: ${HostText.back}');
    leaveForGamePicker(context);
  }

  @override
  Widget build(BuildContext context) {
    return GameScreenShell(
      back: ShellBack(canPop: _stage != _Stage.results, onPopInvoked: _leave),
      controls: _stage == _Stage.playing ? const Controls.game() : const Controls.menus(),
      focusNode: _screenFocus,
      onKeyEvent: _onKey,
      child: _body(),
    );
  }

  Widget _body() {
    if (_stage == _Stage.waiting) return _waitingCard();
    final result = _result;
    return Stack(
      children: [
        Pausable(
          enabled: _stage == _Stage.playing,
          // The rally's own 3-2-Go is the only countdown here: no "Get ready" card before it (T1).
          beat: Duration.zero,
          builder: (context, paused) => KeyedSubtree(
            key: const Key('rallyField'),
            // The host phone's own car and pad, as the puzzle's board reads them; a tablet or a watcher
            // keeps the whole-board fit.
            child: RallyDetailGovernor(
              // Only a phone host that plays here is watched; a tablet and the joined phones keep the full look.
              enabled: ref.watch(ownPlayerIdProvider) != null && !ref.watch(wholeMatchProvider),
              monitor: ref.read(hostDeviceMonitorProvider),
              // The race bar is hidden while the results card is up over this view (race bar S3a). It is not the
              // governor's flag: the bar is shown whether or not the governor watches this phone.
              child: RallyHudLook(
                opacity: ref.watch(raceBarOpacityProvider),
                hidden: _stage == _Stage.results && result != null,
                child: LayoutBuilder(
                  builder: (context, box) {
                    final pad = padClearanceFor(context, ref.watch(hostPadProvider), box.biggest);
                    return RallyClayScopeRoot(
                      child: RallyArtScopeRoot(
                        child: RallyHostView(
                          key: ValueKey(_race),
                          host: ref.read(gameHostProvider),
                          slots: [for (final p in _racers) RallySlot(p.id, SlotKind.phone)],
                          playerIds: [for (final p in _racers) p.id],
                          laps: widget.laps,
                          help: widget.help,
                          drift: widget.drift,
                          timerScale: widget.timerScale,
                          speed: widget.speed,
                          carSize: widget.carSize,
                          round: _round,
                          paused: paused,
                          abandon: ref.read(hostAbandonProvider),
                          onClock: _clocked,
                          onFinished: _finished,
                          playerId: ref.watch(ownPlayerIdProvider),
                          wholeMatch: ref.watch(wholeMatchProvider),
                          padRects: pad.rects,
                          hudRects: pad.hudRects,
                          pxPerMm: pad.pxPerMm,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
        if (_stage == _Stage.results && result != null) _resultsCard(result),
      ],
    );
  }

  /// The waiting card: the game's name, who is in, and Start.
  Widget _waitingCard() {
    final players = ref.watch(gamePlayersProvider);
    final look = ToyLookScope.of(context);
    return HostFrameScreen(
      title: rallyGameName,
      body: Center(
        child: players.isEmpty
            ? Text(HostText.noController, style: ToyType.frame.body.copyWith(color: look.colors.inkSoft))
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final p in players)
                    Padding(
                      padding: const EdgeInsets.only(bottom: ToySizes.space8),
                      child: Text(_labelOf(p), key: Key('rallyWaiting-${p.id}'), style: ToyType.frame.body),
                    ),
                ],
              ),
      ),
      footer: [
        HostButton(
          key: const Key('rallyStart'),
          label: HostText.start,
          autofocus: true,
          onPressed: players.isEmpty ? null : _start,
        ),
      ],
    );
  }

  /// The results card over the race's last frame: the winner's banner, a row per player in place order, and the way on.
  Widget _resultsCard(RoundResult result) {
    final night = ref.watch(partyNightProvider);
    final inNight = night != null;
    final lastRound = night?.isNextRoundTheLast ?? false;
    final rows = [..._racers.where((p) => result.stats.containsKey(p.id))]
      ..sort((a, b) => _placeOf(result, a.id).compareTo(_placeOf(result, b.id)));
    final winner = result.winners.length == 1 ? rows.where((p) => p.id == result.winners.single).firstOrNull : null;
    final title = winner == null ? HostText.draw : ArenaText.wins(_labelOf(winner));
    return HostFrameScreen(
      title: '',
      footerStart: !inNight || lastRound || ref.read(endNightInMenuProvider)
          ? null
          : HostButton(
              key: const Key('endNight'),
              label: NightText.endNightNow,
              icon: Icons.flag,
              onPressed: _endNight,
            ),
      footer: [
        if (inNight)
          HostButton(
            key: const Key('next'),
            label: NightText.next,
            icon: Icons.skip_next,
            focusNode: _firstButton,
            onPressed: _next,
          )
        else
          HostButton(
            key: const Key('rallyAgain'),
            label: HostText.playAgain,
            focusNode: _firstButton,
            onPressed: _again,
          ),
      ],
      body: Align(
        alignment: Alignment.topCenter,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              child: WinnerBanner(key: const Key('winnerBanner'), text: title),
            ),
            const SizedBox(height: ToySizes.space12),
            Flexible(
              child: SingleChildScrollView(
                key: const Key('rallyResultsScroll'),
                child: ToyCard(
                  key: const Key('rallyResults'),
                  padding: const EdgeInsets.symmetric(horizontal: ToySizes.space24, vertical: ToySizes.space8),
                  popIn: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final p in rows)
                        ScoreRow(
                          row: ScoreRowData(
                            rank: _placeOf(result, p.id),
                            number: p.number,
                            name: _labelOf(p),
                            points: 0,
                            character: p.character,
                          ),
                          maxPoints: 0,
                          rowHeight: _resultRowPx,
                          isHighlighted: result.winners.contains(p.id),
                          value: ScoreRowValue(icon: Icons.bolt, text: '${_boltsOf(result, p.id)}'),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// A results row's height, in frame px: tighter than the 52 px line so all eight racers fit the body without a scroll.
  static const _resultRowPx = 34.0;

  static int _placeOf(RoundResult result, String id) => result.stats[id]?['place'] ?? 0;

  static int _boltsOf(RoundResult result, String id) => result.stats[id]?['bolts'] ?? 0;

  /// A player's name on a row: their nickname, or their number when they have none, as the Arena's rows say it.
  static String _labelOf(GamePlayer p) =>
      p.nickname == null || p.nickname!.isEmpty ? 'P${p.number}' : 'P${p.number} ${p.nickname}';
}
