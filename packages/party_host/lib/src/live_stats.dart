import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:connection/connection.dart';
import 'package:metrics/metrics.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import 'device_sampler.dart';
import 'host_device_monitor.dart';
import 'session_recorder.dart';
import 'session_store.dart';
import 'session_uploader.dart';
import 'stats_service.dart';
import 'stats_state.dart';

/// Collects analytics on the host (PRD v2 T17 to T19): joins every phone's
/// metrics batches, ratings and latency with the game's records into one
/// [SessionCollector] per play session, saves it (every minute and at the
/// end), asks for ratings after games, and with consent uploads finished
/// sessions, queued while offline.
///
/// A session starts when the first player joins and ends after [sessionGap]
/// with nobody connected, or when the host app pauses ([pause]). The record
/// translation (messages, rounds, ratings) lives in
/// `src/session_recorder.dart`.
class LiveStats implements StatsService {
  /// Everything it needs is supplied by the host service; [exportDirectory]
  /// and [uploader] come from the shell's storage and build constants, so
  /// this class has no platform code and no secrets (S-e, M12 design §2.6).
  ///
  /// [sessionGap] is how long nobody may be connected before the session
  /// ends (two minutes); [checkpoint] is how often the running session is
  /// saved (one minute). [monitor] reads the host device's battery and heat
  /// (m12 §0.8); without one, as on the TV, nothing is recorded. [clock] and
  /// [random] are injected so tests are deterministic.
  LiveStats({
    required this.server,
    required this.host,
    required this.prefs,
    required this.exportDirectory,
    required this.hostType,
    required this.hostApp,
    this.hostOs,
    LogSink? log,
    this.sessionGap = const Duration(minutes: 2),
    this.checkpoint = const Duration(minutes: 1),
    this.uploader,
    HostDeviceMonitor? monitor,
    DateTime Function()? clock,
    Random? random,
  }) : _log = log ?? ((_) {}),
       _clock = clock ?? DateTime.now,
       _random = random ?? Random.secure() {
    final consent = prefs.getBool(_consentKey);
    _state = StatsState(consent: consent, uploadConfigured: uploader != null, uploaded: _uploadedIds.length);
    _recorder = SessionRecorder(host: host, session: () => _session, log: _log, random: _random);
    _files = SessionStore(exportDirectory: exportDirectory, now: _clock, log: _log);
    _deviceSampler = HostDeviceSampler(
      host: host,
      monitor: monitor ?? const NoHostDeviceMonitor(),
      session: () => _session,
      log: _log,
    );
    _subs.addAll([
      server.changes.listen((_) => _checkPlayers()),
      host.playersChanged.listen((_) => _checkPlayers()),
      server.messages.listen(_recorder.onMessage),
      // Each sample goes under the rate of the view that was running (m12
      // §0.4), which is how the report tells 60 Hz from 30.
      host.stages.listen((s) => _session?.stage(s.playerId, s.stage, s.ms, hz: host.viewRateHz)),
      host.records.listen(_recorder.onRecord),
    ]);
    _pingTimer = Timer.periodic(pingSampleInterval, (_) => _samplePings());
  }

  /// The server whose controllers' messages and heartbeats it records.
  final HostServer server;

  /// The game host whose players, records and stages it records.
  final ServerGameHost host;

  /// Where the consent and the uploaded IDs are kept.
  final SharedPreferences prefs;

  /// Where Export copies the session files.
  final Future<Directory> Function() exportDirectory;

  /// The host type in the summary, e.g. `windows` (PRD v2 M9).
  final String hostType;

  /// The host app's version, e.g. `0.11.0`.
  final String hostApp;

  /// The host's operating system, for a local player's record.
  final String? hostOs;

  /// How long the session stays open with nobody connected.
  final Duration sessionGap;

  /// How often the running session is saved.
  final Duration checkpoint;

  /// Sends one session to the cloud store, or null when this build has none.
  final SessionUploader? uploader;
  final LogSink _log;
  final DateTime Function() _clock;
  final Random _random;

  /// How often every connected phone's ping is sampled while a session runs
  /// (PRD T8: the latency figures).
  static const pingSampleInterval = Duration(seconds: 5);

  /// How long after a failed upload the queue is tried again (PRD v2 T19).
  static const _retryInterval = Duration(minutes: 5);

  static const _consentKey = 'statsConsent';
  static const _uploadedKey = 'uploadedSessions';
  static const _skippedKey = 'skippedSessions';

  final _subs = <StreamSubscription<Object?>>[];
  final _changes = StreamController<StatsState>.broadcast();
  late StatsState _state;
  late final Timer _pingTimer;
  late final SessionRecorder _recorder;
  late final HostDeviceSampler _deviceSampler;
  late final SessionStore _files;
  SessionCollector? _session;

  /// The session endSession is saving: it has left _session, but [session]
  /// still shows it until its file is written.
  SessionCollector? _ending;
  String? _sessionPath;
  Timer? _endTimer;
  Timer? _checkpointTimer;
  final _present = <String>{};

  /// The upload run in flight, if any, and whether another call came meanwhile.
  Future<void>? _running;
  bool _again = false;
  Timer? _retry;

  /// Set by [dispose]: nothing new may start or be scheduled after it (B-019).
  bool _disposed = false;

  /// True from [pause] until [resume]: no session starts while the app is hidden.
  bool _paused = false;

  /// The live session's collector, for tests.
  SessionCollector? get session => _session ?? _ending;

  /// Where session files are kept, once [start] has run.
  Directory? get directory => _directory;
  Directory? _directory;

  @override
  StatsState get state => _state;

  @override
  Stream<StatsState> get changes => _changes.stream;

  Set<String> get _uploadedIds => (prefs.getStringList(_uploadedKey) ?? const []).toSet();

  /// Starts saving in [dir]: counts the saved sessions and uploads any left
  /// from earlier.
  Future<void> start(Directory dir) async {
    await dir.create(recursive: true);
    _directory = dir;
    await _refreshCounts();
    unawaited(uploadNow());
  }

  @override
  void setConsent(bool share) {
    unawaited(prefs.setBool(_consentKey, share));
    _log(share ? 'Stats sharing turned on' : 'Stats sharing turned off');
    _set(_state.copyWith(consent: share));
    if (share) unawaited(uploadNow());
  }

  void _checkPlayers() {
    if (_disposed || _paused) return;
    final now = host.nowMs;
    final connected = <String, ControllerInfo>{for (final c in server.snapshot.connected) c.controllerId: c};
    final locals = {for (final p in host.players.where((p) => p.local)) p.id: p};
    final here = {...connected.keys, ...locals.keys};
    if (here.isNotEmpty && _session == null) _startSession();
    final s = _session;
    if (s == null) return;
    for (final id in here.difference(_present)) {
      if (connected[id] case final c?) {
        _recorder.controllerJoined(s, id, c, atMs: now);
      } else if (locals[id] case final p?) {
        _recorder.localJoined(s, id, p, atMs: now, platform: hostOs ?? '');
      }
    }
    for (final id in _present.difference(here)) {
      s.left(id, now);
    }
    _present
      ..clear()
      ..addAll(here);
    if (here.isEmpty) {
      _endTimer ??= Timer(sessionGap, () => unawaited(endSession()));
    } else {
      _endTimer?.cancel();
      _endTimer = null;
    }
  }

  void _startSession() {
    final now = _clock();
    final id = List.generate(8, (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
    _session = SessionCollector(
      id: id,
      hostType: hostType,
      hostApp: hostApp,
      hostOs: hostOs,
      startedAt: now,
      startMs: host.nowMs,
    );
    String two(int n) => n.toString().padLeft(2, '0');
    final stamp = '${now.year}${two(now.month)}${two(now.day)}-${two(now.hour)}${two(now.minute)}${two(now.second)}';
    final dir = _directory;
    _sessionPath = dir == null ? null : p.join(dir.path, 'session-$stamp-$id.json');
    _log('Stats: session $id started');
    _checkpointTimer = Timer.periodic(checkpoint, (_) => unawaited(_save()));
  }

  /// Ends the session: saves it, and queues it for upload.
  Future<void> endSession() async {
    final s = _session;
    if (s == null) return;
    final path = _sessionPath;
    // The session leaves the field before the first await: a player who is
    // still here, or who joins while the file is written, starts a new
    // session then (B-019), instead of being remembered as present in one
    // that is already saved.
    _ending = s;
    _session = null;
    _sessionPath = null;
    _endTimer?.cancel();
    _endTimer = null;
    _checkpointTimer?.cancel();
    _checkpointTimer = null;
    for (final id in _present) {
      s.left(id, host.nowMs);
    }
    _present.clear();
    await _saveSession(s, path);
    _log('Stats: session ${s.id} saved (${(s.summary(host.nowMs)['durationS'])} s)');
    // A newer session ending now owns `current` and `_ending`: leave both (B-019).
    if (identical(_ending, s)) {
      _ending = null;
      _set(_state.copyWith(current: null));
    }
    await _refreshCounts();
    unawaited(uploadNow());
  }

  /// The host app went to the background: ends the session now, so the file
  /// is saved and queued (B-019). The app's timers stop while it is hidden,
  /// so the session gap would never run out and the record would wait on disk
  /// until the next start.
  @override
  Future<void> pause() {
    // A player change while the file is written must not start a session in
    // the hidden app: its timers are stopped, so that session would never end.
    _paused = true;
    return endSession();
  }

  /// The host app is back in front: retries the sessions [pause] left queued,
  /// then starts a session again for the players who stayed paired, unless a
  /// new [pause] ran during the upload (B-019).
  @override
  Future<void> resume() async {
    _paused = false;
    try {
      await uploadNow();
    } finally {
      // A throwing upload must not leave the paired players without a session.
      _checkPlayers();
    }
  }

  Future<void> _save() async {
    final s = _session;
    if (s == null) return;
    await _saveSession(s, _sessionPath);
  }

  /// Shows [s] as the running summary and writes it to [path]. An ending
  /// session passes its own path, since [endSession] clears [_sessionPath]
  /// before the file is written.
  Future<void> _saveSession(SessionCollector s, String? path) async {
    final summary = s.summary(host.nowMs);
    // The last saved summary stays in the state after the session ends, so
    // the phone's Diagnostics can show it until the app closes (m12 §0.6).
    _set(_state.copyWith(current: summary, lastSaved: summary));
    await _files.save(path, summary);
  }

  void _samplePings() {
    final s = _session;
    if (s == null) return;
    for (final c in server.snapshot.connected) {
      final rtt = c.rttMs;
      if (rtt != null) s.ping(c.controllerId, rtt);
    }
  }

  @override
  Future<List<SessionFile>> sessions() => _files.sessions(_directory);

  @override
  Future<String> exportAll() async {
    await _save();
    return _files.exportAll(_directory);
  }

  @override
  Future<void> uploadNow() {
    if (_disposed || uploader == null || _state.consent != true) return Future<void>.value();
    final running = _running;
    if (running != null) {
      // A run is in flight and may have listed the files before the newest was
      // saved: it runs once more when it ends, however many calls came meanwhile,
      // and this call's future completes after that rerun.
      _again = true;
      return running;
    }
    return _running = _drain();
  }

  /// Runs the upload pass, and once more if [uploadNow] was called meanwhile.
  Future<void> _drain() async {
    try {
      do {
        _again = false;
        await _uploadPass();
        // `_again` is set only by calls made before dispose(), since uploadNow()
        // refuses after it: a rerun after dispose() uploads what dispose() saved.
      } while (_again && _state.consent == true);
    } finally {
      _again = false;
      _running = null;
    }
  }

  Future<void> _uploadPass() async {
    final up = uploader;
    if (up == null) return;
    _retry?.cancel();
    try {
      final done = _uploadedIds;
      final skipped = (prefs.getStringList(_skippedKey) ?? const []).toSet();
      final pending = (await _sessionsOrNone())
          .where((f) => !done.contains(f.id) && !skipped.contains(f.id) && f.path != _sessionPath)
          .toList();
      for (final f in pending) {
        if (_state.consent != true) break;
        if (!hasShareMarks(f.summary)) {
          // Nobody in this file was asked, so it is dropped, not sent (sentry2).
          skipped.add(f.id);
          await prefs.setStringList(_skippedKey, skipped.toList());
          continue;
        }
        final error = await up.upload(uploadableSummary(f.summary));
        if (error != null) {
          _log('Stats: upload failed, trying again later: $error');
          _set(_state.copyWith(lastError: error));
          // dispose() cancelled the timer already: nothing outlives the host (B-019).
          if (!_disposed) _retry = Timer(_retryInterval, () => unawaited(uploadNow()));
          break;
        }
        done.add(f.id);
        await prefs.setStringList(_uploadedKey, done.toList());
        _set(_state.copyWith(lastError: null));
      }
    } finally {
      await _refreshCounts();
    }
  }

  /// The saved sessions; none when the folder is gone (B-019).
  Future<List<SessionFile>> _sessionsOrNone() =>
      sessions().catchError((Object _) => <SessionFile>[], test: (e) => e is FileSystemException);

  Future<void> _refreshCounts() async {
    final files = await _sessionsOrNone();
    final done = _uploadedIds;
    final skipped = (prefs.getStringList(_skippedKey) ?? const []).toSet();
    bool waits(SessionFile f) =>
        !done.contains(f.id) && !skipped.contains(f.id) && f.path != _sessionPath && hasShareMarks(f.summary);
    final waiting = _state.consent == true ? files.where(waits).length : 0;
    _set(_state.copyWith(saved: files.length, waiting: waiting, uploaded: done.length));
  }

  void _set(StatsState s) {
    _state = s;
    if (!_changes.isClosed) _changes.add(s);
  }

  /// Ends the session, stops the timers and the device readings, and closes
  /// the streams.
  Future<void> dispose() async {
    // The listeners go first: a session that ends here must not be replaced
    // by a new one from a change that arrives while its file is written
    // (B-019), since nothing would end that one.
    for (final s in _subs) {
      await s.cancel();
    }
    await endSession();
    await _deviceSampler.dispose();
    _pingTimer.cancel();
    _retry?.cancel();
    _disposed = true;
    await _changes.close();
  }
}
