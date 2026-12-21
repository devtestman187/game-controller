import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../night/map_home_sounds.dart';
import 'feed_codec.dart';
import 'feed_server.dart';
import 'godot_run_record.dart';
import 'godot_sample_home.dart';

part 'godot_map_home_prepare.dart';

/// The platform side of the Godot renderer. The app supplies the real one (a platform channel); tests supply a fake.
abstract interface class GodotSurface {
  /// Starts the Godot activity with the feed's [port] and [token].
  Future<void> launch(int port, String token);

  /// Brings the Godot activity to the front.
  Future<void> front();

  /// Brings the Flutter activity back to the front.
  Future<void> back();

  /// iOS only: the Godot view draws behind the app, which still shows. Android never calls it.
  Future<void> park();

  /// Ends the Godot activity (used when the feed is given up on; a normal night end is the feed's `bye`).
  Future<void> finish();
}

/// Starts a timer. Tests pass a fake so the ready timeout needs no waiting.
typedef GodotTimerFactory = Timer Function(Duration after, void Function() onFire);

/// Starts a repeating tick. Tests pass a fake so the stall watch needs no waiting.
typedef GodotTickFactory = Timer Function(Duration every, void Function() onTick);

/// Drives the Godot map home for one night. The Dart host stays the authority: this only sends what is on screen and
/// listens for `ready`. Godot sends no flow commands.
///
/// Per night: [enterHome] at each map home start, [update] on every change while it shows, [leaveHome] when it ends,
/// [endNight] at night end. The first [enterHome] starts the [FeedServer] and launches Godot; later ones reuse it.
///
/// Fallback: if Godot says no `ready` within [readyTimeout] of the launch, or its client disconnects mid-night, the
/// rest of the night uses today's 2D map home. Nothing pauses or waits. Read [isFallback] and [godotInFront]
/// (this notifies on every change of either): the 2D map home shows whenever [godotInFront] is false, and
/// the host counts as present while [godotInFront] is true.
class GodotMapHome extends ChangeNotifier {
  GodotMapHome({
    required this._surface,
    GodotTimerFactory? timer,
    this._container,
    this._readyTimeout = const Duration(seconds: 10),
    this.keepsRunning = false,
    GodotTickFactory? tick,
    AppLifecycleState? Function()? lifecycle,
    this.onStep,
  }) : _timer = timer ?? Timer.new,
       _tick = tick ?? _periodic,
       _lifecycle = lifecycle ?? _binding;

  /// Records the night's steps for the run record (see godot_run_record.dart). Null: nothing is recorded. A note is
  /// empty unless the step says why (a `problem` says what went wrong).
  final void Function(GodotStep step, String note)? onStep;

  static Timer _periodic(Duration every, void Function() onTick) => Timer.periodic(every, (_) => onTick());

  static AppLifecycleState? _binding() => WidgetsBinding.instance.lifecycleState;

  final GodotSurface _surface;
  final GodotTimerFactory _timer;
  final GodotTickFactory _tick;
  final AppLifecycleState? Function() _lifecycle;
  final ProviderContainer? _container;
  final Duration _readyTimeout;

  /// True on iOS: Godot is started once per app run and stays running, so each night reuses the first night's port and token.
  final bool keepsRunning;
  int? _runPort;
  String? _runToken;

  // Goes up when a night ends, so a start that was still waiting knows its night is over.
  int _night = 0;
  // Done once every feed asked for so far has let go of its port. Only [keepsRunning] waits for it: it needs that port.
  Future<void> _portFree = Future<void>.value();

  FeedServer? _server;
  final List<StreamSubscription<Object?>> _subs = [];
  Timer? _readyTimer;
  // keepsRunning only (iOS): the ready limit as 1 s ticks while resumed, instead of [_readyTimer].
  Timer? _readyWatch;
  int _readyQuiet = 0;
  ProviderSubscription<void>? _sounds;
  bool _starting = false;
  bool _ready = false;
  bool _fallback = false;
  bool _wantShown = false;
  bool _inFront = false;
  // The device asked for 2D for the rest of this map-home visit; cleared when the visit ends.
  bool _twoD = false;
  // The stats Godot sent while in front during this visit. Cleared when a visit starts and when it ends.
  final List<GodotStats> _stats = [];
  // Godot is in front because of the launch, before `ready` (its screen is not shown yet).
  bool _loading = false;
  // keepsRunning only (iOS): Godot runs behind Flutter, parked, from the launch until its first drawn frame. The 2D map
  // keeps showing meanwhile. [_parkedSeq] is the show whose `shown` ends the parking (0: none sent yet).
  bool _parked = false;
  int _parkedSeq = 0;
  int _seq = 0;
  // iOS only: Godot stopped drawing with its socket open. Lasts for the rest of the app run: later nights stay 2D.
  bool _stalled = false;
  // A launch happened since the last `finish` step: the night end records one.
  bool _launched = false;
  Timer? _watch;
  int _quiet = 0;
  // iOS: the loading-screen prepare (see godot_map_home_prepare.dart). Tried once per app run; [_preparing] is set while it runs.
  bool _prepareTried = false;
  Future<void>? _preparing;
  Completer<String?>? _prepareOutcome;
  // The init the host wants Godot to have, and the JSON of the one last sent (null: none sent yet this night).
  FeedInit? _init;
  String? _sentInit;
  FeedHome? _latest;

  /// True once the night has given up on Godot: the 2D map home shows for the rest of the night.
  bool get isFallback => _fallback;

  /// True while the Godot screen is shown and in front. False before ready, between visits and after a fallback.
  ///
  /// The launch brings the Godot activity to the front at once, so it counts as in front from the moment `launch`
  /// returns until `ready` (then it is shown) or a [leaveHome] before `ready` (then Flutter is brought back).
  bool get godotInFront => _inFront || _loading;

  /// Map home starts. Godot is launched the first time this runs in a night.
  Future<void> enterHome({
    required FeedInit init,
    required Map<String, Object?> city,
    FeedVote? vote,
    FeedWait? wait,
    required String title,
    String? line,
    String? startWords,
    bool? voteHere,
    int? myPick,
    FeedHomeFields fields = const FeedHomeFields(),
  }) async {
    final preparing = _preparing;
    if (preparing != null) {
      // The loading screen owns the feed until it ends: this visit waits, then goes on (or stays 2D if it stalled).
      final night = _night;
      await preparing;
      if (night != _night) return;
    }
    if (_fallback || _stalled) return;
    _init = init;
    _wantShown = true;
    _latest = FeedHome(
      seq: 0,
      city: city,
      vote: vote,
      wait: wait,
      title: title,
      line: line,
      startWords: startWords,
      voteHere: voteHere,
      myPick: myPick,
      fields: fields,
    );
    if (_server != null || _starting) {
      if (_ready) {
        _sendInitIfChanged();
        await _sendHomeAndShow();
      }
      return;
    }
    _starting = true;
    final night = _night;
    final FeedServer? server;
    try {
      server = await _startFeed(night);
    } on SocketException {
      if (!keepsRunning || _runPort == null) rethrow;
      if (night != _night) return;
      // The port is taken: this night uses 2D. The next night tries the same port again.
      _starting = false;
      _wantShown = false;
      _fallback = true;
      // An older night's launch may have fronted Godot and left it for this night.
      _surface.back().ignore();
      _step(GodotStep.problem, 'port taken');
      _finishStep();
      notifyListeners();
      return;
    }
    if (server == null) return; // the night ended meanwhile; what is here now belongs to the next one
    if (keepsRunning) {
      _runPort = server.port;
      _runToken = server.token;
    }
    _server = server;
    _starting = false;
    _subs.add(
      server.connected.listen((up) {
        if (up) {
          _step(GodotStep.connected);
        } else {
          _giveUp('disconnected');
        }
      }),
    );
    _subs.add(server.messages.listen(_onMessage));
    _launched = true;
    _step(GodotStep.launch);
    await _surface.launch(server.port, server.token);
    if (_night != night) {
      // The night ended while `launch` ran. On iOS the launch fronts Godot with nothing to end it, so Flutter comes
      // back, unless a newer night already wants the map (its own launch or show handles the front).
      if (keepsRunning && !_wantShown) _surface.back().ignore();
      return;
    }
    if (_server != server || _fallback) return;
    // Left while `launch` was running: the launch brought Godot to the front, so Flutter has to come back.
    if (!_wantShown) _surface.back().ignore();
    // A Godot that was already running can be ready before `launch` returns: then there is nothing to wait for.
    if (_ready) return;
    if (_wantShown) {
      if (keepsRunning) {
        // The launch parks Godot behind Flutter: the 2D map stays up until Godot has drawn.
        _parked = true;
        _parkedSeq = 0;
      } else {
        _loading = true;
        notifyListeners();
      }
    }
    if (keepsRunning) {
      _startReadyWatch();
    } else {
      _readyTimer = _timer(_readyTimeout, () => _giveUp('not ready in time'));
    }
  }

  /// The feed for [night], or null when that night ended before the feed was up (its server is closed again).
  Future<FeedServer?> _startFeed(int night) async {
    final before = _portFree;
    final settled = Completer<void>();
    _portFree = settled.future;
    try {
      if (keepsRunning) await before;
      if (night != _night) return null;
      final port = keepsRunning ? _runPort : null;
      final server = port == null ? await FeedServer.start() : await FeedServer.start(port: port, token: _runToken);
      if (night == _night) return server;
      await server.close();
      return null;
    } finally {
      settled.complete();
    }
  }

  /// Closes [server]; the next feed on the same port waits for this.
  Future<void> _closeFeed(FeedServer server) {
    final closing = server.close();
    // A close that fails must not stop a later night: that night finds out when it asks for the port.
    _portFree = Future.wait([_portFree, closing.then<void>((_) {}, onError: (Object _) {})]);
    return closing;
  }

  /// The city, vote or wait bar changed. Sent at once (also while hidden, so the next show is current).
  ///
  /// A changed [init] (a phone joined late, or the look changed) goes out before the home; an unchanged one is not sent.
  void update({
    FeedInit? init,
    required Map<String, Object?> city,
    FeedVote? vote,
    FeedWait? wait,
    required String title,
    String? line,
    String? startWords,
    bool? voteHere,
    int? myPick,
    FeedHomeFields fields = const FeedHomeFields(),
  }) {
    if (_fallback) return;
    if (init != null) _init = init;
    _latest = FeedHome(
      seq: 0,
      city: city,
      vote: vote,
      wait: wait,
      title: title,
      line: line,
      startWords: startWords,
      voteHere: voteHere,
      myPick: myPick,
      fields: fields,
    );
    if (_ready) {
      _sendInitIfChanged();
      _sendHome();
    }
  }

  /// The device asked for the 2D map home (`leave`): Godot hides and goes to the back for the rest of this map-home
  /// visit, and [godotInFront] reads false from now. The next [enterHome] brings it back; [leaveHome] ends the visit.
  void sendToBack() {
    if (_fallback || !_ready || !_inFront) return;
    _twoD = true;
    _server?.send(FeedHide(seq: _seq));
    _setFront(false);
    _surface.back().ignore();
    _visitHidden();
  }

  /// Map home ends: Godot hides and Flutter comes back. Godot keeps running for the next visit.
  void leaveHome() {
    _twoD = false;
    _wantShown = false;
    if (_parked && !_fallback) {
      // Godot is parked behind Flutter and has not drawn yet: it goes hidden, the 2D map keeps showing.
      if (_ready) _server?.send(FeedHide(seq: _seq));
      _unpark();
      _step(GodotStep.hidden);
      notifyListeners();
      return;
    }
    if (_loading && !_fallback) {
      // Godot came to the front with the launch and is still loading: Flutter comes back, Godot keeps loading.
      _loading = false;
      _surface.back().ignore();
      _step(GodotStep.hidden);
      notifyListeners();
      return;
    }
    if (_fallback || !_ready || !_inFront) return;
    _server?.send(FeedHide(seq: _seq));
    _setFront(false);
    _surface.back().ignore();
    _visitHidden();
  }

  /// The night ends: sends `bye` (Godot finishes itself), stops the feed and resets for the next night.
  Future<void> endNight() async {
    _night++;
    final server = _server;
    _server = null;
    _readyTimer?.cancel();
    _readyTimer = null;
    _stopReadyWatch();
    _closeSounds();
    for (final sub in _subs) {
      unawaited(sub.cancel());
    }
    _subs.clear();
    if (server != null && _ready && !_fallback) server.send(const FeedBye());
    // Everything is reset before the wait for the close, so a night that starts meanwhile is not wiped.
    final closed = server == null ? null : _closeFeed(server);
    _ready = false;
    _fallback = false;
    _wantShown = false;
    _twoD = false;
    _starting = false;
    _init = null;
    _sentInit = null;
    _latest = null;
    _seq = 0;
    final wasFront = godotInFront;
    _inFront = false;
    _loading = false;
    final wasParked = _unpark();
    _stopWatch();
    // Android's `bye` closes the Godot screen; on iOS it stays over the app until Flutter is brought back.
    if (keepsRunning && wasFront && !wasParked) _surface.back().ignore();
    if (wasFront || server != null) notifyListeners();
    if (_launched) _finishStep();
    await closed;
  }

  /// Read-only: what Godot reports (`ready`, `shown` and `stats`), as it arrives. For night logs and measuring only;
  /// nothing in the night reads it.
  Stream<GodotMessage> get reports => _reports.stream;
  final StreamController<GodotMessage> _reports = StreamController<GodotMessage>.broadcast();

  @override
  void dispose() {
    final outcome = _prepareOutcome;
    if (outcome != null && !outcome.isCompleted) outcome.complete('disposed'); // the prepare still takes its cover down
    _unpark();
    _stopWatch();
    _stopReadyWatch();
    unawaited(_reports.close());
    super.dispose();
  }

  void _startWatch() {
    if (!keepsRunning || _watch != null) return;
    _quiet = 0;
    _watch = _tick(const Duration(seconds: 1), _onTick);
  }

  void _stopWatch() {
    _watch?.cancel();
    _watch = null;
    _quiet = 0;
  }

  void _startReadyWatch() {
    _readyWatch?.cancel();
    _readyQuiet = 0;
    _readyWatch = _tick(const Duration(seconds: 1), _onReadyTick);
  }

  void _stopReadyWatch() {
    _readyWatch?.cancel();
    _readyWatch = null;
    _readyQuiet = 0;
  }

  // Counts ticks, never wall time: a block of the main thread at launch also blocks Dart, so one overdue one-shot
  // timer would fire before a queued `ready` is handled. Like the stall watch, a paused or inactive app starts over.
  void _onReadyTick() {
    final state = _lifecycle();
    if (state != null && state != AppLifecycleState.resumed) {
      _readyQuiet = 0;
      return;
    }
    final limit = _readyTimeout.inSeconds < 1 ? 1 : _readyTimeout.inSeconds;
    if (++_readyQuiet < limit) return;
    _stopReadyWatch();
    _giveUp(_parked && _ready ? 'not shown in time' : 'not ready in time');
  }

  /// A parked view ends hidden: Flutter comes back over it. True when Godot was parked. Any ready watch that waits
  /// for the first drawn frame ends with it.
  bool _unpark() {
    if (!_parked) return false;
    _parked = false;
    _parkedSeq = 0;
    if (_ready) _stopReadyWatch();
    _surface.back().ignore();
    return true;
  }

  // Counts ticks, never wall time: a frozen app in the background must not add up to a stall.
  void _onTick() {
    if (!_inFront) {
      _stopWatch();
      return;
    }
    final state = _lifecycle();
    if (state != null && state != AppLifecycleState.resumed) {
      _quiet = 0; // an inactive app stops Godot's drawing on purpose
      return;
    }
    if (++_quiet < 10) return;
    _stalled = true;
    _giveUp('stopped drawing');
  }

  void _onMessage(GodotMessage message) {
    _quiet = 0;
    if (message is! GodotHello) _reports.add(message);
    // An extra hello needs no action here. A shown counts only while Godot is in front: one that arrives after
    // the home was left (hidden is already recorded) is not a position. Stats count the same way (the visit's note).
    if (message is GodotShown) {
      if (_parked && _ready && _parkedSeq != 0 && message.seq == _parkedSeq) {
        // Godot has drawn the map behind Flutter: now it comes to the front.
        unawaited(_frontAfterShown());
      } else if (_inFront) {
        _step(GodotStep.shown);
      }
    }
    if (message is GodotStats && _inFront) _stats.add(message);
    if (message is GodotReady && !_ready && !_fallback) {
      _ready = true;
      _step(GodotStep.ready);
      _readyTimer?.cancel();
      _stopReadyWatch();
      _sendInitIfChanged();
      if (_wantShown) {
        _loading = false; // _sendHomeAndShow sets _inFront in the same step
        // iOS: Godot stays parked and draws behind Flutter; its `shown` for this show brings it to the front.
        unawaited(_sendHomeAndShow());
      } else {
        // The player left while Godot loaded: Godot stays behind Flutter, so the run's position is hidden.
        _sendHome();
        _step(GodotStep.hidden);
      }
    }
  }

  /// Sends the wanted init when its JSON differs from the one last sent (Godot is ready by now). Never twice the same.
  void _sendInitIfChanged() {
    final init = _init;
    if (init == null) return;
    final json = jsonEncode(init.toJson());
    if (json == _sentInit) return;
    _sentInit = json;
    _server?.send(init);
  }

  void _sendHome() {
    final latest = _latest;
    if (latest == null) return;
    _seq++;
    _server?.send(
      FeedHome(
        seq: _seq,
        city: latest.city,
        vote: latest.vote,
        wait: latest.wait,
        title: latest.title,
        line: latest.line,
        startWords: latest.startWords,
        voteHere: latest.voteHere,
        myPick: latest.myPick,
        fields: latest.fields,
      ),
    );
  }

  /// Sends the home and the show. On iOS (keepsRunning) a show while Godot is not in front parks it first: Godot stays
  /// behind Flutter until its `shown` for this show arrives, and the ready watch runs again meanwhile.
  Future<void> _sendHomeAndShow() async {
    _sendHome();
    if (_twoD) return;
    if (keepsRunning && !_inFront) {
      final seq = _seq;
      _parked = true;
      _parkedSeq = seq;
      await _surface.park();
      // A leave during the park already sent back (_unpark): then this show is not sent.
      if (!_parked || _parkedSeq != seq) return;
      _server?.send(FeedShow(seq: seq));
      _startReadyWatch();
      return;
    }
    _server?.send(FeedShow(seq: _seq));
    if (_inFront) return;
    _setFront(true);
    _holdSounds();
    await _surface.front();
  }

  /// Godot drew the parked map: it comes to the front, and the visit counts as shown.
  Future<void> _frontAfterShown() async {
    _parked = false;
    _parkedSeq = 0;
    _stopReadyWatch();
    _setFront(true);
    _holdSounds();
    await _surface.front();
    if (_inFront) _step(GodotStep.shown);
  }

  void _giveUp(String reason) {
    if (_fallback || _server == null) return;
    _step(GodotStep.problem, reason);
    _finishStep();
    _fallback = true;
    _wantShown = false;
    _readyTimer?.cancel();
    _readyTimer = null;
    _stopReadyWatch();
    _closeSounds();
    final wasFront = godotInFront;
    _inFront = false;
    _loading = false;
    final wasParked = _unpark();
    _stopWatch();
    final server = _server;
    _server = null;
    for (final sub in _subs) {
      unawaited(sub.cancel());
    }
    _subs.clear();
    if (server != null) unawaited(_closeFeed(server));
    if (wasFront && !wasParked) _surface.back().ignore();
    _surface.finish().ignore();
    notifyListeners();
  }

  /// Records [step] through [onStep]. A callback that throws must not break the night.
  void _step(GodotStep step, [String note = '']) {
    final record = onStep;
    if (record == null) return;
    try {
      record(step, note);
    } on Object catch (_) {
      // The run record is for reading later; the night goes on without it.
    }
  }

  /// Records `finish` and clears [_launched], so the next night end records none unless it launched again.
  void _finishStep() {
    _launched = false;
    _step(GodotStep.finish);
  }

  void _setFront(bool value) {
    if (_inFront == value) return;
    _inFront = value;
    if (value) {
      _stats.clear();
      _startWatch();
    } else {
      _stopWatch();
      _closeSounds();
    }
    notifyListeners();
  }

  /// The `hidden` step that ends a visit Godot was in front for. Its note is the visit's stats (see [_statsNote]).
  void _visitHidden() {
    _step(GodotStep.hidden, _statsNote());
    _stats.clear();
  }

  /// `stats N fps MIN p95 WORST draws MAX` for this visit, or empty when no stats came in.
  String _statsNote() {
    if (_stats.isEmpty) return '';
    final fps = _stats.map((s) => s.fps).reduce((a, b) => a < b ? a : b);
    final p95 = _stats.map((s) => s.p95Ms).reduce((a, b) => a > b ? a : b);
    final draws = _stats.map((s) => s.draws).reduce((a, b) => a > b ? a : b);
    return 'stats ${_stats.length} fps $fps p95 ${p95.toStringAsFixed(1)} draws $draws';
  }

  void _holdSounds() {
    final container = _container;
    if (container == null || _sounds != null) return;
    _sounds = container.listen(mapHomeSoundsProvider, (_, _) {});
  }

  void _closeSounds() {
    _sounds?.close();
    _sounds = null;
  }
}
