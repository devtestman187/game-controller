import 'dart:async';

import 'package:connection/connection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/night/choice_round_pausable.dart';
import 'package:party_host/src/night/night_flow.dart';
import 'package:party_host/src/night/night_flow_controller.dart';
import 'package:protocol/protocol.dart';

/// A timer that only fires when the test's clock passes it.
class _FakeTimer implements Timer {
  _FakeTimer(this.due, this.fire);

  final Duration due;
  final void Function() fire;
  bool cancelled = false;
  bool fired = false;

  @override
  void cancel() => cancelled = true;

  @override
  bool get isActive => !cancelled && !fired;

  @override
  int get tick => fired ? 1 : 0;
}

/// A scheduler on a clock of its own: nothing waits in real time.
class _Clock {
  Duration now = Duration.zero;
  final List<_FakeTimer> timers = [];

  Timer schedule(Duration after, void Function() fire) {
    final timer = _FakeTimer(now + after, fire);
    timers.add(timer);
    return timer;
  }

  void elapse(Duration by) {
    final target = now + by;
    while (true) {
      final due = timers.where((t) => t.isActive && t.due <= target).toList()..sort((a, b) => a.due.compareTo(b.due));
      if (due.isEmpty) break;
      now = due.first.due;
      due.first.fired = true;
      due.first.fire();
    }
    now = target;
  }
}

final class _Pausable implements NightPausable {
  int paused = 0;
  int resumed = 0;

  @override
  void pause() => paused++;

  @override
  void resume() => resumed++;
}

const _pacing = NightPacing();

/// The fake-clock night: [stops] collects one completer per stop the hook was asked for, with its round and last flag.
final class _Night {
  _Night({int rounds = 2, bool withHook = true}) {
    controller = NightFlowController(rounds: rounds, schedule: clock.schedule, onEvent: events.add, log: logs.add);
    if (withHook) {
      controller.stopHook = (round, last) {
        final done = Completer<void>();
        stops.add((round, last, done));
        return done.future;
      };
    }
    controller.begin();
  }

  final _Clock clock = _Clock();
  final List<NightEvent> events = [];
  final List<String> logs = [];
  final List<(int, bool, Completer<void>)> stops = [];
  late final NightFlowController controller;

  /// Plays round 1 at once and waits its scoreboard card out, so the stop (or the next card) is reached.
  void toScoreboardEnd() {
    controller.startNow();
    controller.roundEnded();
    clock.elapse(_pacing.results);
    expect(controller.flow.stage, NightStage.scoreboard);
    clock.elapse(_pacing.scoreboard);
  }
}

Future<void> _flush() => Future<void>.delayed(Duration.zero);

void main() {
  test('with no stop hook the scoreboard waits its pacing and moves on to the next how-to card as before', () {
    final n = _Night(withHook: false)..toScoreboardEnd();
    expect(n.controller.flow.stage, NightStage.howTo);
    expect(n.controller.isStopActive, isFalse);
  });

  test('with a hook the flow stays at the scoreboard after its pacing until the hook completes', () async {
    final n = _Night()..toScoreboardEnd();
    expect(n.stops.map((s) => (s.$1, s.$2)), [(1, false)], reason: 'the hook is called once with round and last flag');
    expect([n.controller.flow.stage, n.controller.isStopActive], [NightStage.scoreboard, true]);
    n.clock.elapse(_pacing.scoreboard * 3);
    expect(n.controller.flow.stage, NightStage.scoreboard, reason: 'the stop waits for the hook, not for time');
    n.stops.single.$3.complete();
    await _flush();
    expect([n.controller.flow.stage, n.controller.flow.round, n.controller.isStopActive], [NightStage.howTo, 2, false]);
  });

  test('after the last game a completed stop moves on to the ceremony', () async {
    final n = _Night(rounds: 1)..toScoreboardEnd();
    expect(n.stops.single.$2, isTrue, reason: 'the last round is flagged');
    n.stops.single.$3.complete();
    await _flush();
    expect(n.controller.flow.stage, NightStage.ceremony);
  });

  test('a hook that completes after dispose does nothing', () async {
    final n = _Night()..toScoreboardEnd();
    n.controller.dispose();
    n.stops.single.$3.complete();
    await _flush();
    expect(n.controller.flow.stage, NightStage.scoreboard);
  });

  test('a pause during a stop is accepted, pauses every pausable, and resume resumes them', () {
    final n = _Night()..toScoreboardEnd();
    final a = _Pausable();
    final b = _Pausable();
    n.controller
      ..addPausable(a)
      ..addPausable(b);
    expect(n.controller.pause(), isTrue);
    expect(n.events.last, isA<NightPaused>());
    expect([a.paused, b.paused], [1, 1]);
    expect(n.controller.pause(), isFalse, reason: 'a second pause changes nothing');
    expect([a.paused, b.paused], [1, 1]);
    expect(n.controller.resume(), isTrue);
    expect(n.events.last, isA<NightResumed>());
    expect([a.resumed, b.resumed], [1, 1]);
    expect(n.controller.resume(), isFalse, reason: 'a resume without a pause changes nothing');
    expect([a.resumed, b.resumed], [1, 1]);
    expect(n.controller.isStopActive, isTrue, reason: 'the stop goes on after a resume');
  });

  test('a pause at a scoreboard with no stop running returns false', () {
    final n = _Night(withHook: false);
    n.controller.startNow();
    n.controller.roundEnded();
    n.clock.elapse(_pacing.results);
    expect(n.controller.flow.stage, NightStage.scoreboard);
    expect(n.controller.pause(), isFalse);
    expect(n.controller.isPaused, isFalse);
  });

  test(
    'a stop that completes while paused holds the night until resume, which resumes pausables then moves on',
    () async {
      final n = _Night(rounds: 3)..toScoreboardEnd();
      final pausable = _Pausable();
      n.controller.addPausable(pausable);
      n.controller.pause();
      n.stops.single.$3.complete();
      await _flush();
      expect(n.controller.flow.stage, NightStage.scoreboard);
      expect([n.controller.isPaused, n.controller.isStopActive], [true, false]);
      expect(pausable.resumed, 0);

      n.controller.startNow();
      n.controller.next();
      expect(n.controller.flow.stage, NightStage.scoreboard, reason: 'startNow and next do nothing while held');

      expect(n.controller.resume(), isTrue);
      expect(pausable.resumed, 1);
      final kinds = n.events.map((e) => e.runtimeType).toList();
      expect(kinds.sublist(kinds.length - 3), [NightPaused, NightResumed, NightHowTo]);
      expect([n.controller.flow.stage, n.controller.isPaused], [NightStage.howTo, false]);
    },
  );

  test('a hook that throws ends the stop and the night moves on', () async {
    final n = _Night()..toScoreboardEnd();
    n.stops.single.$3.completeError(StateError('boom'));
    await _flush();
    expect([n.controller.flow.stage, n.controller.isStopActive], [NightStage.howTo, false]);
  });

  test('a hook that throws ends the stop, moves on and logs one line with the tag and the error', () async {
    final n = _Night()..toScoreboardEnd();
    n.stops.single.$3.completeError(StateError('boom'));
    await _flush();
    expect(n.logs, hasLength(1));
    expect(n.logs.single, allOf(startsWith('night stop'), contains('boom')));
    expect(n.controller.flow.stage, NightStage.howTo);
  });

  test('a hook that completes normally logs nothing', () async {
    final n = _Night()..toScoreboardEnd();
    n.stops.single.$3.complete();
    await _flush();
    expect(n.logs, isEmpty);
  });

  test('a hook that throws at once ends the stop, moves on and logs the error', () async {
    final n = _Night(withHook: false);
    n.controller.stopHook = (round, last) => throw StateError('boom');
    n.toScoreboardEnd();
    await _flush();
    expect(n.controller.flow.stage, NightStage.howTo);
    expect(n.logs.single, contains('boom'));
  });

  test('startNow and next during a stop do nothing', () {
    final n = _Night()..toScoreboardEnd();
    n.controller.startNow();
    n.controller.next();
    expect(
      [n.controller.flow.stage, n.controller.flow.round, n.controller.isStopActive],
      [NightStage.scoreboard, 1, true],
    );
    expect(n.stops, hasLength(1));
  });

  test('a pause and resume around a stop leave a wrapped choice round with its time left, not frozen', () async {
    final server = HostServer(
      hostId: 'host-1',
      hostName: 'Test TV',
      appVersion: 'test',
      listeners: [InProcessListener()],
    );
    await server.start();
    var nowMs = 0;
    final round = ChoiceRound(
      server: server,
      players: const ['phone-1'],
      setup: ChoiceRoundSetup(
        round: 1,
        title: 'Shop',
        cardsFor: (_) => const [ChoiceCard(id: 'save', title: 'Save +2')],
        defaultId: 'save',
      ),
      timing: ChoiceTiming(
        duration: const Duration(seconds: 30),
        grace: const Duration(seconds: 1),
        nowMs: () => nowMs,
      ),
    );
    final n = _Night()..toScoreboardEnd();
    addTearDown(() async {
      n.controller.dispose();
      await round.dispose();
      await server.dispose();
    });
    round.start();
    ChoiceRoundPausable(round: round, controller: n.controller);

    expect(n.controller.pause(), isTrue);
    expect(round.isPaused, isTrue);
    n.stops.single.$3.complete();
    await _flush();
    nowMs = 5000;
    expect(n.controller.flow.stage, NightStage.scoreboard, reason: 'held while paused');
    expect(n.controller.resume(), isTrue);
    expect(round.isPaused, isFalse, reason: 'the round is not left frozen');
    expect([n.controller.isPaused, n.controller.flow.stage], [false, NightStage.howTo]);
  });
}
