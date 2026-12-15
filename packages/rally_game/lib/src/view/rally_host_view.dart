import 'package:connection/connection.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:game_kit/game_kit.dart';

import '../rally_input_source.dart';
import '../rally_session.dart';
import '../sim/rally_ranking.dart';
import '../sim/rally_rules.dart';
import '../sim/rally_track.dart';
import '../sim/steering_help.dart';
import 'rally_round_result.dart';
import 'rally_snapshot.dart';
import 'rally_viewer.dart';

/// Plays one Wind-Up Rally race full size, as the host's screen. It mirrors the
/// Arena's view: one [RallySession] per mount (so a race that is shown again
/// needs a new key), a Ticker that feeds it frames, and one [onFinished] when
/// the race is over.
class RallyHostView extends StatefulWidget {
  const RallyHostView({
    super.key,
    required this.host,
    required this.slots,
    required this.playerIds,
    required this.laps,
    required this.help,
    this.drift = DriftTiming.normal,
    this.timerScale = 1.0,
    this.speed = 1.0,
    this.carSize = 1.0,
    this.track,
    this.round = 0,
    this.sources = const {},
    this.settings,
    this.paused = false,
    this.abandon,
    this.onClock,
    this.onFinished,
    this.onSession,
    this.playerId,
    this.wholeMatch = true,
    this.padRects = const [],
    this.hudRects = const [],
    this.pxPerMm = 1.0,
  });

  /// The host's own player, when this screen is a phone that plays here: its view follows that car.
  /// Null draws the whole board.
  final String? playerId;

  /// Whether the screen draws the whole board (a tablet or a watcher) instead of following [playerId]'s car.
  final bool wholeMatch;

  /// Where the app draws its own pad and readouts over the board, and its px per millimetre: the camera
  /// keeps the cars in the free area between them.
  final List<Rect> padRects;
  final List<Rect> hudRects;
  final double pxPerMm;

  final GameHost host;

  /// The grid, in slot order (phones and CPU cars).
  final List<RallySlot> slots;

  /// The humans of this round, in join order. They get the places of the result.
  final List<String> playerIds;

  /// Laps to run (3, 4 or 5) and the steering help.
  final int laps;
  final SteeringHelp help;

  /// How soon drifts start and reach tier 1.
  final DriftTiming drift;

  /// The night's timer scale: it stretches the hard stop.
  final double timerScale;

  /// How fast the cars drive: 1.0 is the usual pace.
  final double speed;

  /// How big the cars are drawn and hit: 1.0 is the usual size.
  final double carSize;

  /// The track; null takes the default loop.
  final RallyTrack? track;

  /// The night's round number (part of the race's seed).
  final int round;

  /// Scripted drivers in place of phones, for tests.
  final Map<String, RallyInputSource> sources;

  final HostingSettings? settings;

  /// Nothing moves (the pause menu is open).
  final bool paused;

  /// Fires when the host app lost the round: the session abandons it.
  final Listenable? abandon;

  /// Every frame while the race runs: the time left to the hard stop, in ms.
  final void Function(int timeLeftMs)? onClock;

  /// The race's result, once it is over. Called once.
  final void Function(RoundResult result)? onFinished;

  /// Called with the session made for this mount.
  final void Function(RallySession session)? onSession;

  @override
  State<RallyHostView> createState() => _RallyHostViewState();
}

class _RallyHostViewState extends State<RallyHostView> with SingleTickerProviderStateMixin {
  late final RallySession _session;
  late final Ticker _ticker = createTicker(_tick);
  late RallyFrame _frame;

  /// Whether the result has been reported, so it is reported once.
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _session = RallySession(
      host: widget.host,
      slots: widget.slots,
      track: widget.track,
      round: widget.round,
      laps: widget.laps,
      help: widget.help,
      drift: widget.drift,
      timerScale: widget.timerScale,
      speed: widget.speed,
      carSize: widget.carSize,
      sources: widget.sources,
      settings: widget.settings,
    )..paused = widget.paused;
    _frame = _session.snapshot() as RallyFrame;
    widget.onSession?.call(_session);
    widget.abandon?.addListener(_abandoned);
    _ticker.start();
  }

  @override
  void didUpdateWidget(RallyHostView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _session.paused = widget.paused;
  }

  @override
  void dispose() {
    widget.abandon?.removeListener(_abandoned);
    _ticker.dispose();
    _session.dispose(finished: _finished);
    super.dispose();
  }

  void _abandoned() => _session.abandon();

  void _tick(Duration elapsed) {
    _session.advance(elapsed);
    if (widget.paused || _session.isDisposed) return;
    setState(() => _frame = _session.snapshot() as RallyFrame);
    SchedulerBinding.instance.addPostFrameCallback((_) => _session.drawn());
    final sim = _session.sim;
    final left = RallyRules.hardStopSeconds * sim.timerScale - sim.raceTime;
    widget.onClock?.call((left * 1000).round().clamp(0, 1 << 30));
    if (sim.raceOver && !_finished) {
      _finished = true;
      widget.onFinished?.call(rallyRoundResult(sim, widget.playerIds));
    }
  }

  @override
  Widget build(BuildContext context) => RallyBoard(
    frame: _frame,
    context: (
      roster: {for (final p in widget.host.players) p.id: (number: p.number, name: p.nickname ?? '')},
      playerId: widget.playerId,
      wholeMatch: widget.wholeMatch,
      padRects: widget.padRects,
      hudRects: widget.hudRects,
      pxPerMm: widget.pxPerMm,
      characters: {for (final p in widget.host.players) p.id: ?p.character},
    ),
  );
}
