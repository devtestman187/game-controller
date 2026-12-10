import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/night/opening_clock.dart';
import 'package:party_host/src/night/opening_plan.dart';
import 'package:party_host/src/night/variant.dart';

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
class _FakeScheduler {
  Duration now = Duration.zero;
  final List<_FakeTimer> timers = [];

  Timer schedule(Duration after, void Function() fire) {
    final timer = _FakeTimer(now + after, fire);
    timers.add(timer);
    return timer;
  }

  int get waiting => timers.where((t) => t.isActive).length;

  void elapse(Duration by) {
    final target = now + by;
    while (true) {
      final due = timers.where((t) => t.isActive && t.due <= target).toList()..sort((a, b) => a.due.compareTo(b.due));
      if (due.isEmpty) break;
      final timer = due.first;
      now = timer.due;
      timer.fired = true;
      timer.fire();
    }
    now = target;
  }
}

Duration _s(num seconds) => Duration(milliseconds: (seconds * 1000).round());

class _Rig {
  _Rig({bool long = true, bool awayAtStart = false}) {
    away.value = awayAtStart;
    final plan = OpeningPlan.from(
      night: CityNight.start(playerIds: const ['p1', 'p2']),
      kids: false,
      long: long,
      gameOne: VariantGame.shapeRace,
    );
    clock = OpeningClock(
      plan: plan,
      away: away,
      schedule: scheduler.schedule,
      onDone: ({required bool ranToEnd}) => done.add(ranToEnd),
    );
  }

  final scheduler = _FakeScheduler();
  final away = ValueNotifier<bool>(false);
  final done = <bool>[];
  late final OpeningClock clock;

  void elapse(num seconds) => scheduler.elapse(_s(seconds));
}

void main() {
  group('step-through cards', () {
    test('no time ends a beat: still card 0 after 30 s and after 120 s', () {
      final rig = _Rig();
      rig.elapse(30);
      expect(rig.clock.beat, 0);
      expect(rig.done, isEmpty);
      expect(rig.clock.isDone, isFalse);
      rig.elapse(90);
      expect(rig.clock.beat, 0);
      expect(rig.done, isEmpty);
      expect(rig.clock.isDone, isFalse);
      expect(rig.scheduler.waiting, 1, reason: 'the clock keeps ticking to loop the demo');
    });

    test('the short opening does not end on time either', () {
      final rig = _Rig(long: false);
      rig.elapse(120);
      expect(rig.done, isEmpty);
      expect(rig.clock.beat, 0);
    });

    test('next steps through four cards and the fourth next ends it, ran to its end', () {
      final rig = _Rig();
      rig.elapse(50);
      rig.clock.next();
      expect(rig.clock.beat, 1);
      rig.clock.next();
      expect(rig.clock.beat, 2);
      rig.clock.next();
      expect(rig.clock.beat, 3);
      expect(rig.done, isEmpty);
      rig.clock.next();
      expect(rig.done, [true]);
      expect(rig.clock.isDone, isTrue);
      expect(rig.clock.ranToEnd, isTrue);
      expect(rig.clock.beat, 3, reason: 'the last card stays the index once done');
      expect(rig.scheduler.waiting, 0);
      rig.clock.next();
      expect(rig.done, [true], reason: 'done once');
    });

    test('the short opening is one card: the first next ends it, ran to its end', () {
      final rig = _Rig(long: false);
      rig.clock.next();
      expect(rig.done, [true]);
      expect(rig.clock.ranToEnd, isTrue);
    });

    test('elapsed milliseconds keep counting past the old total (the glide runs from the start)', () {
      final rig = _Rig();
      rig.elapse(2.5);
      expect(rig.clock.elapsedMs, 2500);
      rig.elapse(37.5);
      expect(rig.clock.elapsedMs, 40000);
    });

    test('beatMs counts from the card start and wraps at the card length: 4 s, 6 s, 5 s, 5 s', () {
      final rig = _Rig();
      rig.elapse(3.9);
      expect(rig.clock.beatMs, 3900);
      rig.elapse(0.1);
      expect(rig.clock.beatMs, 0, reason: 'card 1 loops at 4 s');
      rig.elapse(1.0);
      expect(rig.clock.beatMs, 1000);
      rig.clock.next();
      expect(rig.clock.beatMs, 0, reason: 'a new card starts its demo from the top');
      rig.elapse(5.9);
      expect(rig.clock.beatMs, 5900);
      rig.elapse(0.2);
      expect(rig.clock.beatMs, 100, reason: 'card 2 loops at 6 s');
      rig.clock.next();
      rig.elapse(5.5);
      expect(rig.clock.beatMs, 500, reason: 'card 3 loops at 5 s');
      rig.clock.next();
      rig.elapse(12.0);
      expect(rig.clock.beatMs, 2000, reason: 'card 4 loops at 5 s');
    });

    test('the short card loops at 8 s', () {
      final rig = _Rig(long: false);
      rig.elapse(9);
      expect(rig.clock.beatMs, 1000);
    });
  });

  group('skip', () {
    for (final at in [0.0, 4.0, 10.0, 15.0]) {
      test('skip at $at seconds ends at once, done once, not run to its end', () {
        final rig = _Rig();
        rig.elapse(at);
        rig.clock.skip();
        expect(rig.done, [false]);
        expect(rig.clock.isDone, isTrue);
        expect(rig.clock.ranToEnd, isFalse);
        expect(rig.scheduler.waiting, 0);
        rig.elapse(30);
        expect(rig.done, [false]);
      });
    }

    test('skip of the short opening is not run to its end either', () {
      final rig = _Rig(long: false);
      rig.elapse(3);
      rig.clock.skip();
      expect(rig.done, [false]);
    });
  });

  group('away', () {
    test('hidden at 5 seconds freezes the loop, shown later resumes from 5', () {
      final rig = _Rig();
      rig.elapse(5);
      rig.away.value = true;
      rig.elapse(60);
      expect(rig.clock.elapsedMs, 5000);
      expect(rig.clock.beatMs, 1000);
      expect(rig.done, isEmpty);
      expect(rig.scheduler.waiting, 0);
      rig.away.value = false;
      rig.elapse(1);
      expect(rig.clock.elapsedMs, 6000);
      expect(rig.clock.beatMs, 2000);
    });

    test('hidden for more than 30 seconds, then shown, resumes where it stopped', () {
      final rig = _Rig();
      rig.elapse(11);
      rig.away.value = true;
      rig.elapse(45);
      rig.away.value = false;
      expect(rig.clock.elapsedMs, 11000);
      expect(rig.done, isEmpty);
      rig.elapse(100);
      expect(rig.done, isEmpty, reason: 'a long absence ends nothing');
    });

    test('hidden twice freezes twice', () {
      final rig = _Rig();
      rig.elapse(2);
      rig.away.value = true;
      rig.elapse(10);
      rig.away.value = false;
      rig.elapse(3);
      rig.away.value = true;
      rig.elapse(10);
      expect(rig.clock.elapsedMs, 5000);
      rig.away.value = false;
      rig.elapse(15);
      expect(rig.clock.elapsedMs, 20000);
      expect(rig.done, isEmpty);
    });

    test('away from the start waits until shown', () {
      final rig = _Rig(awayAtStart: true);
      rig.elapse(30);
      expect(rig.clock.elapsedMs, 0);
      expect(rig.scheduler.waiting, 0);
      rig.away.value = false;
      rig.elapse(20);
      expect(rig.clock.elapsedMs, 20000);
      expect(rig.done, isEmpty);
    });

    test('next while hidden still steps the card', () {
      final rig = _Rig();
      rig.away.value = true;
      rig.clock.next();
      expect(rig.clock.beat, 1);
    });

    test('skip while hidden ends at once and leaves no timer', () {
      final rig = _Rig();
      rig.elapse(5);
      rig.away.value = true;
      rig.clock.skip();
      expect(rig.done, [false]);
      rig.away.value = false;
      rig.elapse(30);
      expect(rig.done, [false]);
      expect(rig.scheduler.waiting, 0);
    });
  });

  group('done once and dispose', () {
    test('done fires exactly once across completion, skip and away changes', () {
      final rig = _Rig();
      for (var i = 0; i < 4; i++) {
        rig.clock.next();
      }
      rig.clock.skip();
      rig.away.value = true;
      rig.away.value = false;
      rig.elapse(60);
      rig.clock.skip();
      expect(rig.done, [true]);
      expect(rig.clock.ranToEnd, isTrue);
    });

    test('skip twice fires done once', () {
      final rig = _Rig();
      rig.clock.skip();
      rig.clock.skip();
      expect(rig.done, [false]);
    });

    test('dispose cancels the timer: nothing waits and done never fires', () {
      final rig = _Rig();
      rig.elapse(6);
      rig.clock.dispose();
      expect(rig.scheduler.waiting, 0);
      rig.away.value = true;
      rig.away.value = false;
      expect(rig.scheduler.waiting, 0);
      rig.elapse(60);
      expect(rig.done, isEmpty);
    });

    test('dispose while hidden leaves no timer when shown', () {
      final rig = _Rig();
      rig.elapse(6);
      rig.away.value = true;
      rig.clock.dispose();
      rig.away.value = false;
      expect(rig.scheduler.waiting, 0);
    });
  });
}
