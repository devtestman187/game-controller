import 'dart:async';

import 'package:connection/connection.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:protocol/protocol.dart';

import 'game_module.dart';
import 'game_registry.dart';
import 'hosting_settings.dart';

/// What a phone shows when it can't draw the game it's sent (m12 §4): this app
/// version has no module for the game, or the game's snapshots are newer. It
/// says what to do next, in words an 8-year-old reads.
const updateAppText = 'Update the app to see this game';

/// What a phone shows when its app is newer than its host (m14 §5): the host
/// sends snapshots this app has moved past, so the TV needs the update. An
/// unknown game says [updateAppText]: the phone can't tell whose side is old.
const updateHostText = 'Update the screen to see this game';

/// One frame as the view keeps it: the host's message and its decoded
/// snapshot.
typedef _PlayedFrame = ({FrameMessage frame, GameSnapshot snapshot});

/// Draws the game a host shows (m12 §4): buffers its frames, draws them
/// smoothly through [ViewerTiming], and measures them in [stats].
///
/// It draws nothing before a [ViewStarted], and ignores frames then and after
/// a [ViewEnded]. A game this app doesn't know, or one whose snapshots are a
/// newer version, is shown as [updateAppText] until the next start; one whose
/// snapshots are an older version is shown as [updateHostText], so the phone
/// says which side to update (m14 §5). Otherwise
/// it waits for the first frame, then draws each Ticker frame with the playout
/// delay the arrivals ask for: the older frame, lerped towards the newer one,
/// never past the newest.
///
/// [nowMs] must be the same clock the frames' arrivals are taken on
/// (`ControllerClient.nowMs`), so the delay is measured on one clock (D3).
class FrameView extends StatefulWidget {
  const FrameView({
    required this.views,
    required this.registry,
    required this.stats,
    required this.nowMs,
    this.playerId,
    this.wholeMatch = false,
    this.padRects = const [],
    this.hudRects = const [],
    required this.pxPerMm,
    this.settings = HostingSettings.defaults,
    this.onSounds,
    this.onDrawn,
    super.key,
  });

  /// The client's view events (`ControllerClient.view`): the game's start,
  /// its frames and its end, in the order the host sent them.
  final Stream<ViewEvent> views;

  /// Every game this app version can draw, by module ID.
  final GameRegistry registry;

  /// The client's measurements: reset on view_start, one sample and one count
  /// per frame.
  final ViewerStats stats;

  /// This phone's clock in ms, taken when a frame is handled
  /// (`ControllerClient.nowMs`).
  final int Function() nowMs;

  /// This phone's player, for the frames it acknowledges and for
  /// [ViewContext.playerId]. Null for a phone that only watches.
  final String? playerId;

  /// Whether the viewer draws the whole match rather than this phone's own
  /// side, for [ViewContext.wholeMatch]: this phone has the room for both
  /// sides (a tablet, m12-phone-layout §0.6).
  final bool wholeMatch;

  /// Where this phone's app draws its pad, in this view's own px, for
  /// [ViewContext.padRects]: the game keeps what it adds over the screen clear
  /// of it (m12-opponent-mirror rule 3). Empty where nothing is drawn over the
  /// game.
  final List<Rect> padRects;

  /// Where this phone's app draws its own readouts over the game, in this view's
  /// own px, for [ViewContext.hudRects]. Empty where it draws none.
  final List<Rect> hudRects;

  /// This phone's px per millimetre, for [ViewContext.pxPerMm]: what the game
  /// needs to draw a mark at a physical size (m12-opponent-mirror rule 7). The
  /// app knows its own screen; the game can't read it from what it's given.
  final double pxPerMm;

  /// How much playout the phone may buffer ([HostingSettings.maxPlayoutFrames]).
  final HostingSettings settings;

  /// A frame's sound names, as the render time first reaches it (m12 §2.3):
  /// the app plays them. Each frame's sounds come once, in the order the
  /// frames ran, so a phone that draws two frames in one tick hears both in
  /// turn. Null plays nothing.
  final void Function(List<String> names)? onSounds;

  /// Each frame the view starts drawing, as the snapshot it draws (M14 r5 5):
  /// an app keeps the last one, so its results card can show the picture the
  /// round left, as the host's own card does. Called once per frame, on the
  /// tick that first draws it. Null reports nothing.
  final void Function(GameSnapshot snapshot)? onDrawn;

  @override
  State<FrameView> createState() => _FrameViewState();
}

class _FrameViewState extends State<FrameView> with SingleTickerProviderStateMixin {
  StreamSubscription<ViewEvent>? _subscription;
  late final Ticker _ticker = createTicker(_tick);

  ViewerTiming? _timing;
  PlayoutBuffer<_PlayedFrame>? _buffer;
  GameViewer? _viewer;
  bool _needsUpdate = false;
  String _updateText = updateAppText;

  // What the last tick picked: the frames to draw and how far between them.
  _PlayedFrame? _a;
  _PlayedFrame? _b;
  double _t = 0;

  /// The host's step number of the last frame whose sounds were reported, or
  /// null before a start this view can show: a frame at or below it has had
  /// its turn (m12 §2.3).
  int? _soundsReportedN;

  @override
  void initState() {
    super.initState();
    _listen();
  }

  @override
  void didUpdateWidget(FrameView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.views != oldWidget.views) {
      unawaited(_subscription?.cancel());
      _listen();
    }
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    _ticker.dispose();
    super.dispose();
  }

  void _listen() => _subscription = widget.views.listen(_onEvent, onError: _onStreamError);

  /// An error event on the stream is logged by its type alone (never its text, which may hold what a peer sent) and
  /// the subscription goes on.
  void _onStreamError(Object error, StackTrace stack) => debugPrint('View stream error: ${error.runtimeType}');

  void _onEvent(ViewEvent event) {
    try {
      _handle(event);
    } on Object catch (e) {
      // Whatever a malformed message does in here ends with that message, not the receive path.
      debugPrint('View event dropped: ${e.runtimeType}');
    }
  }

  void _handle(ViewEvent event) {
    switch (event) {
      case ViewStarted(:final start):
        _start(start);
      case ViewFrame(:final frame, :final arrivedAtMs):
        _addFrame(frame, arrivedAtMs);
      case ViewEnded():
        _stop();
      case HostAway() || HostBack() || PlayerAway() || PlayerBack():
        // Frames stop while the game waits for a player (the host, or one who
        // dropped) and come back with them; the view keeps drawing its newest
        // frame either way (m12 §2.10, m12 bug 1107d).
        break;
    }
  }

  /// Starts over for [start]: a new game, its timing, stats and buffer.
  void _start(ViewStartMessage start) {
    final module = widget.registry.moduleFor(start.game);
    GameViewer? viewer;
    if (module != null && module.snapshotVersion == start.snapshotVersion) {
      try {
        viewer = module.createViewer(start.setup);
      } on Object catch (e) {
        // A setup this viewer can't read is a game it can't draw either.
        debugPrint('Setup dropped: ${e.runtimeType}');
        viewer = null;
      }
    }
    _viewer = viewer;
    _needsUpdate = viewer == null;
    _updateText = _updateTextFor(module, start);
    _timing = viewer == null ? null : ViewerTiming(hz: start.hz, maxPlayoutFrames: widget.settings.maxPlayoutFrames);
    _buffer = viewer == null ? null : PlayoutBuffer<_PlayedFrame>();
    if (viewer != null) {
      widget.stats.reset(hz: start.hz);
      // A new game's frames count from their own first step. A rejoin sends
      // the newest frame again, so one frame's sounds may replay: accepted
      // (m12 §0.2).
      _soundsReportedN = null;
    }
    _forgetDrawn();
    if (viewer == null) {
      _ticker.stop();
    } else if (!_ticker.isActive) {
      // A rejoin sends view_start again while the view is still running.
      _ticker.start();
    }
    setState(() {});
  }

  /// Buffers [frame] for the playout, after measuring its arrival.
  void _addFrame(FrameMessage frame, int arrivedAtMs) {
    final timing = _timing;
    final buffer = _buffer;
    final viewer = _viewer;
    if (timing == null || buffer == null || viewer == null) return;
    final jitter = timing.addFrame(atMs: frame.atMs, arrivedAtMs: arrivedAtMs);
    widget.stats.frameArrived(frame.n, jitterMs: jitter);
    final GameSnapshot snapshot;
    try {
      snapshot = viewer.decode(frame.snapshot);
    } on Object catch (e) {
      // The frame doesn't fit this app version's snapshots (a FormatException, or a TypeError or RangeError from a
      // decoder that didn't check): drop it, log its error type only, and keep drawing the ones that do. The next
      // start says "update the app".
      debugPrint('Frame dropped: ${e.runtimeType}');
      return;
    }
    buffer.add((frame: frame, snapshot: snapshot), frame.atMs);
  }

  /// The words for a start this app can't draw: which side is behind, when
  /// the snapshot versions say so (m14 §5).
  static String _updateTextFor(GameModule? module, ViewStartMessage start) =>
      module != null && module.snapshotVersion > start.snapshotVersion ? updateHostText : updateAppText;

  /// Back to drawing nothing: the game ended, or the app couldn't show it.
  void _stop() {
    final wasActive = _viewer != null || _needsUpdate;
    _viewer = null;
    _needsUpdate = false;
    _timing = null;
    _buffer = null;
    _forgetDrawn();
    _ticker.stop();
    if (wasActive) setState(() {});
  }

  void _forgetDrawn() {
    _a = null;
    _b = null;
    _t = 0;
  }

  void _tick(Duration _) {
    final timing = _timing;
    final buffer = _buffer;
    if (timing == null || buffer == null) return;
    final renderAtMs = timing.renderAtMs(widget.nowMs());
    // Before pick drops the frames the render time has passed: their sounds
    // play once each, oldest first (m12 §2.3).
    _reportSounds(buffer, renderAtMs);
    final pick = buffer.pick(renderAtMs);
    if (pick == null) return;
    final isNewA = !identical(pick.a, _a);
    if (!isNewA && identical(pick.b, _b) && pick.t == _t) return;
    final a = pick.a;
    _a = a;
    _b = pick.b;
    _t = pick.t;
    if (isNewA) {
      widget.onDrawn?.call(a.snapshot);
      // The draw time is the Flutter frame that shows it, not this tick.
      WidgetsBinding.instance.addPostFrameCallback((_) => _reportDrawn(a));
    }
    setState(() {});
  }

  /// Reports the sounds of every kept frame up to [renderAtMs], in step order,
  /// once per frame: a frame at or below the last reported step has had its
  /// turn, and a frame with no sounds still moves that step up (m12 §2.3).
  void _reportSounds(PlayoutBuffer<_PlayedFrame> buffer, double renderAtMs) {
    final onSounds = widget.onSounds;
    if (onSounds == null) return;
    var last = _soundsReportedN;
    for (final held in buffer.frames) {
      if (held.atMs > renderAtMs) break;
      final frame = held.frame.frame;
      if (last != null && frame.n <= last) continue;
      if (frame.sounds.isNotEmpty) onSounds(frame.sounds);
      last = frame.n;
    }
    _soundsReportedN = last;
  }

  /// Measures the draw of [a], once per frame: the touch_to_frame sample.
  void _reportDrawn(_PlayedFrame a) {
    if (!mounted || !identical(a, _a)) return;
    final playerId = widget.playerId;
    widget.stats.frameDrawn(playerId == null ? null : a.frame.acks[playerId], widget.nowMs());
  }

  @override
  Widget build(BuildContext context) {
    final viewer = _viewer;
    if (viewer == null) return _needsUpdate ? Center(child: Text(_updateText)) : const SizedBox.shrink();
    final a = _a;
    if (a == null) return const SizedBox.shrink();
    final b = _b;
    final snapshot = b == null ? a.snapshot : a.snapshot.lerpTo(b.snapshot, _t);
    return viewer.build(context, _toDraw(snapshot), (
      roster: a.frame.roster,
      characters: a.frame.characters,
      playerId: widget.playerId,
      wholeMatch: widget.wholeMatch,
      padRects: widget.padRects,
      hudRects: widget.hudRects,
      pxPerMm: widget.pxPerMm,
    ));
  }

  /// The snapshot the viewer draws, after the lerp: one seam for whatever the
  /// phone adds to the host's picture. A `LocalEcho` would apply here, drawing
  /// this phone's own input before the host's frame shows it (m12 §2.5); it
  /// isn't built until the measurement asks for it, so this returns [snapshot]
  /// unchanged.
  GameSnapshot _toDraw(GameSnapshot snapshot) => snapshot;
}
