part of 'godot_map_home.dart';

/// The extra platform calls for the iOS loading screen. Kept apart from [GodotSurface] so that surface's many fakes
/// need no change. ChannelGodotSurface implements both and also serves Android; needsPrepare is what keeps it iOS only
/// (keepsRunning).
abstract interface class GodotPrepareSurface {
  /// Puts a cover (a picture with [words] and a spinner) over the app, and returns once it is on screen.
  Future<void> cover(String words);

  /// Starts the engine for the feed's [port] and [token] without bringing it to the front. False: it did not start.
  Future<bool> start(int port, String token);

  /// Takes the cover away. Safe when none is up.
  Future<void> uncover();
}

/// How many resumed 1 s ticks the preparing may take before it gives up (and 3D stays off for the app run).
const int _prepareLimitTicks = 20;

/// Preparing the map behind a cover (iOS only): the first start of the engine freezes the app for seconds, so it
/// happens once, under a cover, before the host starts. The first night then joins the same run.
extension GodotMapHomePrepare on GodotMapHome {
  /// True when [prepare] would run: iOS, a surface with the prepare calls, not tried in this app run, no run yet,
  /// and no stall, fallback, open feed or start in progress.
  bool get needsPrepare =>
      keepsRunning &&
      _surface is GodotPrepareSurface &&
      !_prepareTried &&
      _runPort == null &&
      !_stalled &&
      !_fallback &&
      _server == null &&
      !_starting &&
      _preparing == null;

  /// Starts the engine behind a cover, draws a sample map once, then says `bye`, closes the feed and takes the cover
  /// down. Never throws; returns when done, whatever happened. Does nothing unless [needsPrepare].
  Future<void> prepare({required String words}) async {
    if (!needsPrepare) return;
    _prepareTried = true;
    final surface = _surface as GodotPrepareSurface;
    final done = Completer<void>();
    _preparing = done.future;
    try {
      await _prepareRun(surface, words);
    } on Object catch (_) {
      // Never throws: the cover is already down (see _prepareRun's finally).
    } finally {
      _preparing = null;
      done.complete();
    }
  }

  Future<void> _prepareRun(GodotPrepareSurface surface, String words) async {
    final outcome = Completer<String?>();
    _prepareOutcome = outcome;
    void end(String? failure) {
      if (!outcome.isCompleted) outcome.complete(failure);
    }

    FeedServer? feed;
    Timer? watch;
    final subs = <StreamSubscription<Object?>>[];
    var ready = false;
    var engineStarted = false;
    String? failure;
    try {
      try {
        _step(GodotStep.prepare, 'cover');
        failure = 'cover failed';
        await surface.cover(words);
        failure = 'feed failed';
        final server = await _startFeed(_night);
        if (server == null) {
          failure = 'night ended';
        } else {
          feed = server;
          _runPort = server.port;
          _runToken = server.token;
          subs.add(
            server.connected.listen((up) {
              if (up) {
                _step(GodotStep.prepare, 'connected');
              } else {
                end('closed before shown');
              }
            }),
          );
          final sample = godotSampleHome();
          subs.add(
            server.messages.listen((message) {
              if (message is GodotReady && !ready) {
                ready = true;
                _step(GodotStep.prepare, 'ready');
                server.send(godotSampleInit());
                server.send(sample);
                server.send(FeedShow(seq: sample.seq));
              } else if (message is GodotShown && message.seq == sample.seq) {
                _step(GodotStep.prepare, 'shown');
                end(null);
              }
            }),
          );
          var quiet = 0;
          watch = _tick(const Duration(seconds: 1), () {
            final state = _lifecycle();
            if (state != null && state != AppLifecycleState.resumed) {
              quiet = 0;
              return;
            }
            if (++quiet < _prepareLimitTicks) return;
            _stalled = true;
            end('not shown in time');
          });
          _step(GodotStep.prepare, 'launch');
          failure = 'start failed';
          engineStarted = await surface.start(server.port, server.token);
          if (engineStarted) failure = await outcome.future;
        }
      } on Object catch (_) {
        // `failure` already names the stage that threw.
      }
      if (failure == null) {
        _step(GodotStep.prepared);
      } else {
        _step(GodotStep.problem, failure);
        _step(GodotStep.finish);
      }
    } finally {
      watch?.cancel();
      for (final sub in subs) {
        unawaited(sub.cancel());
      }
      final server = feed;
      if (server != null && ready) {
        try {
          server.send(const FeedBye());
        } on Object catch (_) {}
      }
      try {
        await _surface.back();
      } on Object catch (_) {}
      try {
        await surface.uncover();
      } on Object catch (_) {}
      if (server != null) {
        try {
          await _closeFeed(server);
        } on Object catch (_) {}
      }
      if (!engineStarted) {
        // No engine runs on that port: the first night picks a fresh one.
        _runPort = null;
        _runToken = null;
      }
      _prepareOutcome = null;
    }
  }
}
