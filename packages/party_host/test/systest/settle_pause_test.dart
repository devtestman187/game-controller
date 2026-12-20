import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show FlutterError;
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

  systestWidgets('Godot coming to the front during a pump that never returns does not stall settle; no pumps overlap', (
    tester,
  ) async {
    final t = await openSystest(tester);
    t.pauseSlice = const Duration(milliseconds: 10);
    var inFront = false;
    var calls = 0;
    var running = 0;
    var overlapped = false;
    final gates = <Completer<void>>[];
    // The activity stops before the frame is drawn: this pump returns only when Flutter is back in front.
    t.pumpFrame = (time) {
      calls++;
      if (running > 0) overlapped = true;
      running++;
      if (calls > 1) {
        running--;
        return Future<void>.value(); // Flutter is in front again: a frame is drawn at once
      }
      final gate = Completer<void>();
      gates.add(gate);
      inFront = true; // Godot comes to the front while the pump is pending
      return gate.future.whenComplete(() => running--);
    };
    t.pauseWhile = () => inFront;

    // Without the fix this await never returns (the test timeout fails it).
    await t.settle();
    expect(calls, 1, reason: 'the stuck pump was started once');
    await t.settle();
    expect(calls, 1, reason: 'still in front: no new pump while the old one is pending');

    // Flutter comes back: the frame is drawn, the pending pump returns, then settle pumps again.
    inFront = false;
    gates.first.complete();
    await t.settle();
    expect(calls, 2);
    expect(overlapped, isFalse, reason: 'the second pump started only after the first returned');
  }, timeout: _ten);

  systestWidgets('with a pump still pending plain expect throws, expectSync checks, and close waits for that pump', (
    tester,
  ) async {
    final t = await openSystest(tester);
    var inFront = false;
    final gate = Completer<void>();
    // As the real pump: guarded, and it returns only when Flutter is back in front.
    t.pumpFrame = (time) => TestAsyncUtils.guard<void>(() {
      inFront = true;
      return gate.future;
    });
    var drawNext = false;
    t.pauseWhile = () {
      if (drawNext && !gate.isCompleted) gate.complete(); // whoever waits for the owed frame gets it
      return inFront;
    };
    await t.settle();
    inFront = false; // Flutter is in front again, but its frame is not drawn yet

    Object? conflict;
    try {
      expect(1, 1);
    } on FlutterError catch (e) {
      conflict = e;
    }
    expectSync(conflict.toString(), contains('Guarded function conflict'));
    expectSync(1, 1);

    // The night may end here: closing the host pumps, so it must let the pending pump return first.
    drawNext = true;
    await t.close();
    expect(tester.takeException(), isNull);
  }, timeout: _ten);

  systestWidgets('close waits for a pending pump while Godot is still in front', (tester) async {
    final t = await openSystest(tester);
    t.pauseSlice = const Duration(milliseconds: 10);
    final gate = Completer<void>();
    var asked = 0;
    var closing = false;
    var inFront = false;
    t.pumpFrame = (time) => TestAsyncUtils.guard<void>(() {
      inFront = true;
      return gate.future;
    });
    t.pauseWhile = () {
      // Godot leaves a little after the close began, and only then is the owed frame drawn.
      if (closing && ++asked > 3) {
        inFront = false;
        if (!gate.isCompleted) gate.complete();
      }
      return inFront;
    };
    await t.settle();
    closing = true;
    await t.close();
    expect(tester.takeException(), isNull);
    expect(gate.isCompleted, isTrue);
  }, timeout: _ten);

  test('the rig a device night runs checks with expectSync only: a pump may be pending at any of its checks', () {
    final rig = File('test/systest/city_rig.dart').readAsStringSync();
    expect(RegExp(r'\bexpect\(').allMatches(rig), isEmpty);
    expect(RegExp(r'\bexpectSync\(').allMatches(rig), isNotEmpty);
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
