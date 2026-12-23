import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:connection/connection.dart';
import 'package:controller/src/host/host_start_sheet.dart';
import 'package:controller/src/host/phone_host.dart';
import 'package:controller/src/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' as party;
import 'package:party_host/testing.dart' as party_test;
import 'package:protocol/protocol.dart';

import 'support/host_app.dart';
import 'support/pump_app.dart';
import 'support/test_font.dart';

/// The host's own work runs in the real event loop, outside the test's clock, and a busy PC slows it down. These tests
/// slow it down on purpose, by a fixed real time, and check that the waits in `support/host_app.dart` give a slow host
/// the time their comment promises (a real-time budget, not only a count of 16 ms steps). The delay is longer than the
/// step loop's own real floor (313 steps of 5 ms plus the pumps), so a wait that counts steps alone gives up first.

/// How long the probes hold the host's work back, in real time.
const _slow = Duration(seconds: 4);

/// A stall past the wait's old 15 s real budget: a press that lands after 16 s on a heavily loaded PC.
const _stall = Duration(seconds: 16);

/// Waits [d] of real time: a timer of the root zone, which the test's fake clock never moves.
Future<void> _realDelay(Duration d) {
  final done = Completer<void>();
  Zone.root.createTimer(d, done.complete);
  return done.future;
}

/// An advertiser that answers [_slow] late, in real time. The host's start waits for it, so "started" is late.
class _SlowAdvertiser extends party_test.FakeAdvertiser {
  @override
  Future<void> start({required String serviceName, required int port, required Map<String, String> txt}) async {
    await _realDelay(_slow);
    await super.start(serviceName: serviceName, port: port, txt: txt);
  }
}

/// The own player's client with every input held back [delay] of real time before it reaches the host: a pad press that
/// takes its time on a loaded machine. Everything else is the real client's.
class _SlowInputClient extends ControllerClient {
  _SlowInputClient(this.real, this.delay) : super(identity: real.identity, connector: WebSocketConnector());

  final ControllerClient real;
  final Duration delay;

  @override
  ClientSnapshot get snapshot => real.snapshot;

  @override
  Stream<ClientSnapshot> get changes => real.changes;

  @override
  int get nowMs => real.nowMs;

  @override
  int get inputsSent => real.inputsSent;

  @override
  Stream<HapticEventMessage> get hapticEvents => real.hapticEvents;

  @override
  int get hapticsReceived => real.hapticsReceived;

  @override
  GameLayoutMessage get layout => real.layout;

  @override
  Stream<GameLayoutMessage> get layouts => real.layouts;

  @override
  StatusMessage get status => real.status;

  @override
  Stream<StatusMessage> get statuses => real.statuses;

  @override
  Stream<ViewEvent> get view => real.view;

  @override
  void sendInput(
    Set<ControllerButton> buttons, {
    int dx = 0,
    int dy = 0,
    double? ax,
    double? ay,
    ({double x, double y})? left,
    ({double x, double y})? right,
  }) {
    final held = Set<ControllerButton>.of(buttons);
    heldQueuedMs ??= _clock.elapsedMilliseconds;
    Zone.root.createTimer(delay, () {
      heldSentMs ??= _clock.elapsedMilliseconds;
      real.sendInput(held, dx: dx, dy: dy, ax: ax, ay: ay, left: left, right: right);
    });
  }

  /// Real ms (on [_clock]) when the first input was queued, and when its held copy was sent on; null before.
  int? heldQueuedMs;
  int? heldSentMs;

  /// Real ms (on [_clock]) when the host's server first took an input from the pad; null before.
  ///
  /// Clock base: the same as [heldSentMs] ([_clock]). The host's server clock (`gameHost.nowMs`, which stamps
  /// `inputArrivedAtMs`) is a different base, so the stamp is converted: [_clock] now minus the input's age on the
  /// server clock (nowMs - arrivedAt). The host has no stream of its messages that a test can reach, so a root-zone
  /// timer (outside the test's fake clock) looks every 2 ms; the stamp is good to about that.
  int? heldReceivedMs;
  Timer? _watch;

  /// Starts watching [host] for the pad's first input after now; cancelled by [stopWatching] or at the test's end.
  void watchHost(PhoneHost host) {
    final gh = host.service.gameHost;
    final id = real.identity.controllerId;
    final before = gh.inputArrivedAtMs(id);
    _watch = Zone.root.createPeriodicTimer(const Duration(milliseconds: 2), (_) {
      final at = gh.inputArrivedAtMs(id);
      if (at == null || at == before) return;
      heldReceivedMs ??= _clock.elapsedMilliseconds - (gh.nowMs - at);
      stopWatching();
    });
    addTearDown(stopWatching);
  }

  void stopWatching() {
    _watch?.cancel();
    _watch = null;
  }
}

/// The first session save a test makes, with its file closed [_slowClose] late in real time; [open] counts the session
/// temp files still open for writing.
class _SlowSave {
  int open = 0;
  int saves = 0;

  /// What [IOOverrides] makes of `File(path)`: only the first session temp file is slow.
  File file(String path) {
    final real = Zone.root.run(() => File(path));
    return path.endsWith('.json.tmp') && saves == 0 ? _SlowCloseFile(real, this) : real;
  }
}

const _slowClose = Duration(seconds: 2);

class _SlowCloseFile implements File {
  _SlowCloseFile(this.real, this.save);

  final File real;
  final _SlowSave save;

  @override
  String get path => real.path;

  @override
  Future<File> writeAsString(
    String contents, {
    FileMode mode = FileMode.write,
    Encoding encoding = utf8,
    bool flush = false,
  }) {
    final handle = real.openSync(mode: mode)..writeStringSync(contents);
    save.open++;
    save.saves++;
    final done = Completer<File>();
    Zone.root.createTimer(_slowClose, () {
      handle.closeSync();
      save.open--;
      done.complete(this);
    });
    return done.future;
  }

  @override
  Future<File> rename(String newPath) => real.rename(newPath);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The real clock the diagnostics count on.
final _clock = Stopwatch()..start();

/// What happened to the held input, for a failure's message: real ms from the tap to the wait's start, when the held
/// input was sent, when the host's server received it, when the host logged the pause, and the host's phase now.
String _diag(WidgetTester tester, _SlowInputClient slow, int tapMs, int waitStartMs) {
  final now = _clock.elapsedMilliseconds;
  final paused = hostContainer(tester).read(logProvider).lines.where((l) => l.message.contains('Round paused'));
  final pausedMs = paused.isEmpty ? null : now - DateTime.now().difference(paused.last.time).inMilliseconds;
  return 'tap to wait start ${waitStartMs - tapMs} ms; input queued at ${slow.heldQueuedMs}, sent at ${slow.heldSentMs}, '
      'host received at ${slow.heldReceivedMs}, host paused at $pausedMs (all real ms on one clock; tap at $tapMs, wait start at $waitStartMs, give-up at $now); '
      'host phase ${hostPhase(tester)}';
}

/// The shared [holdPause], with this file's diagnostics added to the failure message.
Future<void> _holdPause(WidgetTester tester, PhoneHost host, _SlowInputClient slow, Duration delay, int tapMs) =>
    holdPause(tester, host, delay: delay, diagnostics: () => _diag(tester, slow, tapMs, _clock.elapsedMilliseconds));

/// Puts the slow client in the pad's place; returns it and the real one, to put back before the host stops.
({_SlowInputClient slow, ControllerClient real}) _slowPad(
  WidgetTester tester,
  PhoneHost host, [
  Duration delay = _slow,
]) {
  final notifier = hostContainer(tester).read(ownClientProvider.notifier);
  final real = hostContainer(tester).read(ownClientProvider)!;
  final slow = _SlowInputClient(real, delay)..watchHost(host);
  notifier.set(slow);
  return (slow: slow, real: real);
}

void main() {
  setUpAll(loadPuzzles);
  setUpAll(loadHostFonts);

  testWidgets('A: a host whose start answers 4 s late in real time still starts, within the wait', (tester) async {
    await pumpHostApp(tester, advertiser: _SlowAdvertiser());
    final host = await enterHostMode(tester, choice: HostChoice.onDevice, gameList: false);
    expect(host.started, isTrue);
    await tester.runAsync(host.dispose);
  });

  testWidgets('D: a host ended while it is still starting leaves no timer behind', (tester) async {
    await pumpHostApp(tester);
    await tester.tap(find.byKey(const Key('hostGame')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('hostOnDevice')));
    await settle(tester);
    final host = hostOf(tester);
    // The server has its port, and the start still has its address read to come: as far as joinPhone's first wait goes.
    await until(tester, () => host.service.state.host.port != null, () => 'The host did not start listening');
    expect(host.started, isFalse, reason: 'the case needs a start that is still running');
    await disposeHost(tester, host);
    // This checks the helper only: PhoneHost.dispose itself does not stop a start that is still running.
    expect(host.started, isTrue, reason: 'disposeHost lets the start finish before it disposes the host');
  });

  testWidgets('E: a paused host whose session file closes late is saved before disposeHost returns', (tester) async {
    final save = _SlowSave();
    await IOOverrides.runZoned(() async {
      await pumpHostApp(tester);
      final host = await enterHostMode(tester);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await disposeHost(tester, host);
      expect(save.saves, 1, reason: 'the pause made the one save, the slow one');
      expect(save.open, 0, reason: 'the session file is closed before the temp folder is deleted');
      expect(host.service.stats.state.saved, 2, reason: 'the paused session and the one after the resume are counted');
    }, createFile: save.file);
  });

  testWidgets('B: the floating Pause, delivered 4 s late in real time, still pauses the round', (tester) async {
    await pumpHostApp(tester);
    final host = await soloRound(tester);
    expect(hostPhase(tester), party.RoundPhase.playing);
    final pad = _slowPad(tester, host);
    final tapMs = _clock.elapsedMilliseconds;
    await _holdPause(tester, host, pad.slow, _slow, tapMs);
    final waitStartMs = _clock.elapsedMilliseconds;
    // The phase is none for any round end, so the pause itself is asserted: its menu is up.
    await until(
      tester,
      () => hostPhase(tester) == party.RoundPhase.none && find.byKey(const Key('pauseMenu')).evaluate().isNotEmpty,
      () => 'The floating Pause did not pause: ${_diag(tester, pad.slow, tapMs, waitStartMs)}',
    );
    hostContainer(tester).read(ownClientProvider.notifier).set(pad.real);
    await tester.runAsync(host.dispose);
  });

  testWidgets('B3: the floating Pause, delivered 16 s late in real time (a loaded PC), still shows the pause menu', (
    tester,
  ) async {
    await pumpHostApp(tester);
    final host = await soloRound(tester);
    expect(hostPhase(tester), party.RoundPhase.playing);
    final pad = _slowPad(tester, host, _stall);
    final tapMs = _clock.elapsedMilliseconds;
    await _holdPause(tester, host, pad.slow, _stall, tapMs);
    final waitStartMs = _clock.elapsedMilliseconds;
    await until(
      tester,
      () => find.byKey(const Key('pauseMenu')).evaluate().isNotEmpty,
      () => 'The pause menu did not show: ${_diag(tester, pad.slow, tapMs, waitStartMs)}',
    );
    hostContainer(tester).read(ownClientProvider.notifier).set(pad.real);
    await tester.runAsync(host.dispose);
  });

  testWidgets('C: the wait gives real time its 30 s budget even when each step is cheap (a fast PC)', (tester) async {
    await pumpHostApp(tester);
    // Something that comes true 20 s of real time from now. A wait that only counts 16 ms steps reaches its 29 s test
    // clock cap after about 1813 cheap steps (13 s of real time here) and gives up before it.
    var ready = false;
    Zone.root.createTimer(const Duration(seconds: 20), () => ready = true);
    await until(tester, () => ready, () => 'The 20 s of real time did not pass within the wait');
  });

  testWidgets('B2: the floating Pause, delivered 4 s late in real time, still shows the pause menu', (tester) async {
    await pumpHostApp(tester);
    final host = await soloRound(tester);
    expect(hostPhase(tester), party.RoundPhase.playing);
    final pad = _slowPad(tester, host);
    final tapMs = _clock.elapsedMilliseconds;
    await _holdPause(tester, host, pad.slow, _slow, tapMs);
    final waitStartMs = _clock.elapsedMilliseconds;
    await until(
      tester,
      () => find.byKey(const Key('pauseMenu')).evaluate().isNotEmpty,
      () => 'The pause menu did not show: ${_diag(tester, pad.slow, tapMs, waitStartMs)}',
    );
    hostContainer(tester).read(ownClientProvider.notifier).set(pad.real);
    await tester.runAsync(host.dispose);
  });
}
