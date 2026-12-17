import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'systest_support.dart';

const _ten = Timeout(Duration(seconds: 10));

void main() {
  systestWidgets('a paused settle returns without pumping', (tester) async {
    final t = await openSystest(tester);
    var fired = false;
    // A fake-clock timer fires only when a pump moves the clock past it.
    final timer = Timer(const Duration(milliseconds: 10), () => fired = true);
    addTearDown(timer.cancel);
    t.pauseWhile = () => true;
    await t.settle();
    expect(fired, isFalse, reason: 'no pump ran while paused');
  }, timeout: _ten);

  systestWidgets('until completes when what runs inside the paused settles ends the pause; pumping then resumes', (
    tester,
  ) async {
    final t = await openSystest(tester);
    var fired = false;
    final timer = Timer(const Duration(milliseconds: 10), () => fired = true);
    addTearDown(timer.cancel);
    var released = false;
    var doneCalls = 0;
    t.pauseWhile = () => !released;
    await t.until(() {
      // The night's own work (a fired schedule, a vote) runs from here, between the settles.
      doneCalls++;
      if (doneCalls == 3) released = true;
      return doneCalls >= 4;
    });
    expect(doneCalls, 4);
    expect(fired, isTrue, reason: 'the pump ran once the hook returned false');
  }, timeout: _ten);

  systestWidgets('a pause that never ends fails the night, naming godotInFront, after the cap', (tester) async {
    final t = await openSystest(tester);
    t.pauseSlice = const Duration(milliseconds: 10);
    t.pauseCap = const Duration(milliseconds: 50);
    t.pauseWhile = () => true;
    var settles = 0;
    Object? failure;
    try {
      for (; settles < 20; settles++) {
        await t.settle();
      }
    } on TestFailure catch (e) {
      failure = e;
    }
    expect(failure, isNotNull, reason: 'the cap must fail the night');
    expect(failure.toString(), contains('godotInFront'));
    expect(failure.toString(), contains('no frames'));
    expect(settles, 5, reason: 'five 10 ms slices fit the 50 ms cap; the sixth fails');
  }, timeout: _ten);

  systestWidgets('with no pause hook settle pumps at once', (tester) async {
    final t = await openSystest(tester);
    var fired = false;
    final timer = Timer(const Duration(milliseconds: 10), () => fired = true);
    addTearDown(timer.cancel);
    await t.settle();
    expect(fired, isTrue);
  });
}
