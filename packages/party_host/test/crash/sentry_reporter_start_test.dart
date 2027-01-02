import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/crash/sentry_reporter.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

/// One library for the whole app: what overlapping and failing starts and
/// stops leave behind. No library is started here: start, scope and close are
/// stand-ins, and the address is made up.
void main() {
  late List<String> calls;

  /// Held starts and closes wait on these.
  late Completer<void>? startGate;
  late Completer<void>? closeGate;
  late bool startFails;

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    SentryCrashReporter.forgetLibrary();
    calls = [];
    startGate = null;
    closeGate = null;
    startFails = false;
  });
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  SentryCrashReporter reporter() => SentryCrashReporter(
    dsn: 'https://made-up@127.0.0.1/1',
    release: '1.2.3',
    environment: 'debug',
    start: (configure) async {
      calls.add('start');
      await startGate?.future;
      if (startFails) throw StateError('made up');
      await configure(SentryFlutterOptions());
    },
    scope: (callback) async => callback(Scope(SentryFlutterOptions())),
    close: () async {
      calls.add('close');
      await closeGate?.future;
    },
  );

  test('a start that throws closes the library, and the error goes up', () async {
    startFails = true;
    final only = reporter();
    await expectLater(only.enable(), throwsStateError);
    expect(calls, ['start', 'close']);
    expect(only.enabled, isFalse);
  });

  test('overlapping enables on two reporters start once', () async {
    startGate = Completer();
    final first = reporter();
    final second = reporter();
    var secondDone = false;
    final one = first.enable();
    final two = second.enable().then((_) => secondDone = true);
    await pumpEventQueue();
    expect(secondDone, isFalse, reason: 'the second call waits for the first');
    startGate!.complete();
    await Future.wait([one, two]);
    expect(calls, ['start']);
    expect(first.enabled, isTrue);
    expect(second.enabled, isTrue);
  });

  test('an enable after the library runs starts nothing', () async {
    await reporter().enable();
    await reporter().enable();
    expect(calls, ['start']);
  });

  test('after a failed start a new try works', () async {
    startGate = Completer();
    startFails = true;
    final one = expectLater(reporter().enable(), throwsStateError);
    final two = expectLater(reporter().enable(), throwsStateError);
    startGate!.complete();
    await Future.wait([one, two]);
    expect(calls, ['start', 'close']);

    startFails = false;
    final again = reporter();
    await again.enable();
    expect(calls, ['start', 'close', 'start']);
    expect(again.enabled, isTrue);
  });

  test('after disable() a new try works', () async {
    final first = reporter();
    await first.enable();
    await first.disable();
    expect(first.enabled, isFalse);

    final again = reporter();
    await again.enable();
    expect(calls, ['start', 'close', 'start']);
    expect(again.enabled, isTrue);
  });

  test('a no during the start ends with the library closed', () async {
    startGate = Completer();
    final first = reporter();
    final on = first.enable();
    final off = reporter().disable();
    startGate!.complete();
    await Future.wait([on, off]);
    expect(calls, ['start', 'close']);
    expect(first.enabled, isFalse);
  });

  test('a yes after that no, still during the start, keeps it running', () async {
    startGate = Completer();
    final first = reporter();
    final on = first.enable();
    final off = first.disable();
    final onAgain = first.enable();
    startGate!.complete();
    await Future.wait([on, off, onAgain]);
    expect(calls, ['start']);
    expect(first.enabled, isTrue);
  });

  test('a yes while the library closes starts it again afterwards', () async {
    final first = reporter();
    await first.enable();
    closeGate = Completer();
    final off = first.disable();
    final on = first.enable();
    await pumpEventQueue();
    expect(calls, ['start', 'close']);
    closeGate!.complete();
    await Future.wait([off, on]);
    expect(calls, ['start', 'close', 'start']);
    expect(first.enabled, isTrue);
  });
}
