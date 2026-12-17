import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'systest_support.dart';

void main() {
  systestWidgets('settle skips the pump while the pause hook holds, then pumps as usual', (tester) async {
    final t = await openSystest(tester);
    var fired = false;
    // A fake-clock timer fires only when a pump moves the clock past it.
    final timer = Timer(const Duration(milliseconds: 10), () => fired = true);
    addTearDown(timer.cancel);
    final firedAtCheck = <bool>[];
    var checks = 0;
    t.pauseWhile = () {
      firedAtCheck.add(fired);
      return ++checks <= 3;
    };
    await t.settle();
    expect(checks, 4, reason: 'three paused slices, then one false that lets the pump run');
    expect(firedAtCheck, [false, false, false, false], reason: 'no pump ran while paused');
    expect(fired, isTrue, reason: 'the pump ran once the hook returned false');
  });

  systestWidgets('with no pause hook settle pumps at once', (tester) async {
    final t = await openSystest(tester);
    var fired = false;
    final timer = Timer(const Duration(milliseconds: 10), () => fired = true);
    addTearDown(timer.cancel);
    await t.settle();
    expect(fired, isTrue);
  });
}
