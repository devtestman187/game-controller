import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/crash/sentry_reporter.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

/// What the reporter asks the crash library for. No library is started here:
/// the start and the scope are stand-ins, and the address is made up.
void main() {
  late SentryFlutterOptions options;
  late Scope scope;
  late List<String> calls;

  // Android starts only with the app's files folder (sentry_reporter_ids_test);
  // nothing asked about here differs between the platforms.
  setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.windows);
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  setUp(() async {
    SentryCrashReporter.forgetLibrary();
    options = SentryFlutterOptions();
    scope = Scope(options);
    calls = [];
    final reporter = SentryCrashReporter(
      dsn: 'https://made-up@127.0.0.1/1',
      release: '1.2.3',
      environment: 'debug',
      start: (configure) async {
        calls.add('start');
        await configure(options);
      },
      scope: (callback) async {
        calls.add('scope');
        await callback(scope);
      },
    );
    await reporter.enable();
  });

  test('a library that cannot take the user is closed again', () async {
    SentryCrashReporter.forgetLibrary(); // setUp left one running.
    var closed = 0;
    final reporter = SentryCrashReporter(
      dsn: 'https://made-up@127.0.0.1/1',
      release: '1.2.3',
      environment: 'debug',
      start: (configure) async => configure(SentryFlutterOptions()),
      scope: (callback) async => throw StateError('made up'),
      close: () async => closed++,
    );
    await expectLater(reporter.enable(), throwsStateError);
    expect(closed, 1);
    expect(reporter.enabled, isFalse);
  });

  test('no sessions, no client reports', () {
    expect(options.enableAutoSessionTracking, isFalse);
    expect(options.sendClientReports, isFalse);
  });

  test('no performance measurements', () {
    expect(options.enableAutoPerformanceTracing, isFalse);
    expect(options.tracesSampleRate, isNull);
  });

  test('no replay, no picture of the screen, no personal data', () {
    expect(options.replay.sessionSampleRate, anyOf(isNull, 0));
    expect(options.replay.onErrorSampleRate, anyOf(isNull, 0));
    expect(options.attachScreenshot, isFalse);
    expect(options.attachViewHierarchy, isFalse);
    expect(options.sendDefaultPii, isFalse);
  });

  test('everybody is the same user, set right after the start', () {
    expect(calls, ['start', 'scope']);
    expect(scope.user?.id, 'player');
    expect(scope.user?.username, isNull);
    expect(scope.user?.email, isNull);
    expect(scope.user?.ipAddress, isNull);
  });
}
