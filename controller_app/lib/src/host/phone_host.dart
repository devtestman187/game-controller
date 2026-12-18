import 'dart:async';

import 'package:connection/connection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:party_host/party_host.dart' as party;
import 'package:shared_preferences/shared_preferences.dart';

import '../host_grace.dart';

/// What a [PhoneHost] is built from: the host's inputs, which the app's root
/// scope supplies to `party_host`, this phone's own controller identity, and
/// the log of the start it is part of (m12 bug 1108b). [monitor] reads this
/// phone's battery and heat for the session summary, and [uploader] sends the
/// finished sessions to the stats store (null in a build with no project): the
/// host service it builds takes both from here, not from the provider graph
/// (m12 §0.1, M14 r5 8).
typedef PhoneHostInputs = ({
  SharedPreferences prefs,
  LogBuffer log,
  party.HostIdentity identity,
  party.HostDirectories directories,
  party.Advertiser advertiser,
  ControllerIdentity controller,
  party.HostDeviceMonitor monitor,
  party.SessionUploader? uploader,
  party.HostStartLog start,
  Duration? heartbeatTimeout,
});

/// Builds the host this app runs; a test overrides it with its own inputs.
typedef PhoneHostBuilder = PhoneHost Function(PhoneHostInputs inputs, {required bool playsHere});

/// What this host's own app lifecycle callbacks need (B-019): the log a
/// failure goes to, and the stats the background and the return drive. The app
/// gives the host service's own stats; a test passes a fake to count the calls.
typedef _AppServices = ({LogSink log, party.StatsService stats});

/// The phone as a host (m12 §2.7, D1): the service, the link this phone's own
/// player pairs on when it plays here, and the presence that pauses a round
/// while the app is hidden. No Riverpod here, so the facts the UI asks
/// ([live], [disposed]) are plain fields.
class PhoneHost {
  PhoneHost._(this.service, this.listener, this.client, this.playsHere, this._start, this._app, [this._nowMs]);

  /// Builds the host the phone app runs: the server, and, when this phone
  /// plays here ("Play on this phone"), the in-process link for its own
  /// player and the client on the other end of it. "Show on this device" makes
  /// the phone the game's screen, like the TV, so [playsHere] false builds no
  /// link and no client and pairs no player (m12 bug 1108a rule A).
  /// [nowMs] is the clock the presence measures a hidden period on; a test
  /// moves it, the app leaves it out. [stats] is what the app lifecycle
  /// drives (B-019): the host service's own, and a test passes a fake to count
  /// the calls.
  factory PhoneHost.live(
    PhoneHostInputs inputs, {
    required bool playsHere,
    int Function()? nowMs,
    party.StatsService? stats,
  }) {
    final listener = playsHere ? InProcessListener() : null;
    final service = party.LiveHostService(
      prefs: inputs.prefs,
      log: inputs.log,
      identity: inputs.identity,
      directories: inputs.directories,
      advertiser: inputs.advertiser,
      inProcess: listener,
      monitor: inputs.monitor,
      uploader: inputs.uploader,
      heartbeatTimeout: inputs.heartbeatTimeout,
    );
    final client = playsHere
        ? ControllerClient(
            identity: inputs.controller,
            connector: InProcessConnector(listener!),
            log: inputs.log.sink('own'),
          )
        : null;
    return PhoneHost._(service, listener, client, playsHere, inputs.start, (
      log: inputs.log.sink('host'),
      stats: stats ?? service.stats,
    ), nowMs);
  }

  /// The log of the start that built this host: what its steps' ms count on
  /// (m12 bug 1108b).
  final party.HostStartLog _start;

  /// The app's own log and stats, which this host's lifecycle callbacks use
  /// (B-019).
  final _AppServices _app;

  /// The host service: the server, the stats and the games. The live class,
  /// not `HostService`, because only it has `start()` — as the TV app holds
  /// it (`tv_host_setup.dart`).
  final party.LiveHostService service;

  /// Whether this phone's own player plays the game it hosts: true for "Play
  /// on this phone", false for "Show on this device" (C34, m12 bug 1108a).
  final bool playsHere;

  /// The link the own player pairs on: one process, no socket, no port. Null
  /// when this phone plays no part in the game it hosts.
  final InProcessListener? listener;

  /// This phone's own player, as the host sees it; null when it has none.
  final ControllerClient? client;

  /// The navigator the host's games live in. `HostGames` installs it, and
  /// [abandon] comes back to it.
  final gamesKey = GlobalKey<NavigatorState>();

  /// The clock the presence measures a hidden period on; null means the real
  /// one.
  final int Function()? _nowMs;

  /// True while the Godot map home is in front (null: never). The app reports hidden then, but this phone still hosts:
  /// the presence and the stats treat it as shown. Set by the app before [start].
  bool Function()? godotInFront;

  party.HostPresence? _presence;
  AppLifecycleListener? _lifecycle;

  /// The app's pause began behind Godot, so the matching resume is not one to retry the stats for.
  bool _pausedBehindGodot = false;
  StreamSubscription<ClientSnapshot>? _paired;
  final _disposed = Completer<void>();
  bool _started = false;

  /// False from the moment [dispose] runs: a stopped host is never shown.
  bool get live => !_disposed.isCompleted;

  /// Completes when the host has stopped; the host route pops itself then.
  Future<void> get disposed => _disposed.future;

  /// True once [start] has finished: the server is listening, its addresses
  /// are read and it is advertised. "Show on this device" pairs no own player,
  /// so this is what its screens — and its tests — wait for, where a phone
  /// that plays here waits for its player (m12 bug 1108a).
  bool get started => _started;

  /// True while the app is hidden (m12 §2.10): the game pauses then, and a
  /// round hidden for longer than [hostGraceS] is abandoned. Before [start]
  /// there is no round to pause, so this never goes away.
  ValueListenable<bool> get away => _presence?.away ?? const party.NeverAway();

  /// Starts the server, then pairs the own player on the link: the listener
  /// has to be running first, since [InProcessListener.connect] throws until
  /// it is. A host that plays no part in the game it hosts has no client and
  /// pairs nobody (m12 bug 1108a rule A).
  Future<void> start() async {
    await service.start();
    _start.step(party.HostStartStep.serviceStarted);
    if (!live) {
      _started = true;
      return;
    }
    final state = service.state;
    final client = this.client;
    if (client != null) {
      client.connect(
        // A placeholder host id: the welcome replaces it before anything is
        // saved, and this client keeps no tokens (m12 §3).
        HostAddress.local(hostId: client.identity.controllerId, name: state.hostName),
        code: state.host.pairingCode,
      );
      _notePaired(client);
    }
    final presence = _presence = party.HostPresence(
      host: service,
      onAbandon: abandon,
      nowMs: _nowMs,
      godotInFront: () => godotInFront?.call() ?? false,
    );
    _lifecycle = AppLifecycleListener(
      onHide: presence.hidden,
      onShow: () => unawaited(presence.shown()),
      // The system stops the host's timers once the app is in the background,
      // so the session is ended and queued there, and the queue is retried
      // when the app is back (B-019). Behind the Godot map home the app is
      // hidden too, but the host's timers run on: nothing to end or retry.
      onPause: () {
        _pausedBehindGodot = godotInFront?.call() ?? false;
        if (!_pausedBehindGodot) _statsStep(_app.stats.pause, 'Stats pause');
      },
      onResume: () {
        if (_pausedBehindGodot) {
          _pausedBehindGodot = false;
          return;
        }
        _statsStep(_app.stats.resume, 'Stats resume');
      },
    );
    _started = true;
  }

  /// Runs a stats step from an app lifecycle callback, which must never throw
  /// (B-019): a failure is logged and the host carries on.
  void _statsStep(Future<void> Function() step, String what) =>
      unawaited(step().catchError((Object e) => _app.log('$what failed: $e')));

  /// Logs the own player's pairing, once: the start's line for it (m12 bug
  /// 1108b). The subscription ends with the host, or with the pairing itself.
  void _notePaired(ControllerClient client) {
    _paired = client.changes.listen((snapshot) {
      if (!snapshot.isConnected) return;
      _start.step(party.HostStartStep.ownPlayerPaired);
      final paired = _paired;
      _paired = null;
      unawaited(paired?.cancel());
    });
  }

  /// Back to the game picker: the app stayed hidden too long (m12 §2.10).
  /// True when a round was ended; false with nothing playing.
  bool abandon() {
    // The overlay is inside the games navigator, so "back to the picker"
    // finds that one and not the app's.
    final context = gamesKey.currentState?.overlay?.context;
    return context != null && party.abandonRound(context);
  }

  /// Stops everything and releases the port. Calling it again does nothing.
  Future<void> dispose() async {
    if (_disposed.isCompleted) return;
    _lifecycle?.dispose();
    _presence?.dispose();
    await _paired?.cancel();
    _paired = null;
    final client = this.client;
    if (client != null) await client.dispose();
    final listener = this.listener;
    if (listener != null) await listener.stop();
    await service.dispose();
    _disposed.complete();
  }
}
