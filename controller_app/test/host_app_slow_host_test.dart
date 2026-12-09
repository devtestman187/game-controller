import 'dart:async';

import 'package:connection/connection.dart';
import 'package:controller/src/host/host_start_sheet.dart';
import 'package:controller/src/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' as party;
import 'package:party_host/testing.dart' as party_test;
import 'package:protocol/protocol.dart';

import 'support/host_app.dart';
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
    Zone.root.createTimer(delay, () => real.sendInput(held, dx: dx, dy: dy, ax: ax, ay: ay, left: left, right: right));
  }
}

/// Puts the slow client in the pad's place; returns the real one, to put back before the host stops.
ControllerClient _slowPad(WidgetTester tester) {
  final notifier = hostContainer(tester).read(ownClientProvider.notifier);
  final real = hostContainer(tester).read(ownClientProvider)!;
  notifier.set(_SlowInputClient(real, _slow));
  return real;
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

  testWidgets('B: the floating Pause, delivered 4 s late in real time, still pauses the round', (tester) async {
    await pumpHostApp(tester);
    final host = await soloRound(tester);
    expect(hostPhase(tester), party.RoundPhase.playing);
    final real = _slowPad(tester);
    await tester.tap(find.byKey(const Key('floatingPause')));
    await until(tester, () => hostPhase(tester) == party.RoundPhase.none, () => 'The floating Pause did not pause');
    hostContainer(tester).read(ownClientProvider.notifier).set(real);
    await tester.runAsync(host.dispose);
  });

  testWidgets('B3: Start on the pad, delivered 16 s late in real time (a loaded PC), still shows the pause menu', (
    tester,
  ) async {
    await pumpHostApp(tester);
    final host = await soloRound(tester);
    expect(hostPhase(tester), party.RoundPhase.playing);
    final real = hostContainer(tester).read(ownClientProvider)!;
    hostContainer(tester).read(ownClientProvider.notifier).set(_SlowInputClient(real, _stall));
    await pressStart(tester);
    await untilShown(tester, find.byKey(const Key('pauseMenu')), 'The pause menu');
    hostContainer(tester).read(ownClientProvider.notifier).set(real);
    await tester.runAsync(host.dispose);
  });

  testWidgets('B2: Start on the pad, delivered 4 s late in real time, still shows the pause menu', (tester) async {
    await pumpHostApp(tester);
    final host = await soloRound(tester);
    expect(hostPhase(tester), party.RoundPhase.playing);
    final real = _slowPad(tester);
    await pressStart(tester);
    await untilShown(tester, find.byKey(const Key('pauseMenu')), 'The pause menu');
    hostContainer(tester).read(ownClientProvider.notifier).set(real);
    await tester.runAsync(host.dispose);
  });
}
