import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/crash/sentry_reporter.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

/// The library's own scope call only logs what goes wrong in it; the reporter
/// has to hear of it to close again. The real library runs here, with a made-up
/// address and a transport that drops everything.
void main() {
  Future<void> startLibrary() => Sentry.init((options) {
    options
      ..dsn = 'https://made-up@127.0.0.1/1'
      ..transport = _DropAll();
  });

  tearDown(Sentry.close);

  test('what goes wrong in the scope call comes back to the caller', () async {
    await startLibrary();
    await expectLater(sentryScope((scope) async => throw StateError('made up')), throwsStateError);
  });

  test('a scope call that works sets what it was given', () async {
    await startLibrary();
    await sentryScope((scope) => scope.setUser(SentryUser(id: 'player')));
    String? id;
    await Sentry.configureScope((scope) => id = scope.user?.id);
    expect(id, 'player');
  });

  test('a library that is not running is an error', () async {
    await expectLater(sentryScope((scope) {}), throwsStateError);
  });

  test('a reporter on a library that is not running is closed and stays off', () async {
    var closed = 0;
    final reporter = SentryCrashReporter(
      dsn: 'https://made-up@127.0.0.1/1',
      release: '1.2.3',
      environment: 'debug',
      filesFolder: () async => throw StateError('not asked on this platform'),
      start: (configure) async {},
      close: () async => closed++,
    );
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await expectLater(reporter.enable(), throwsStateError);
    expect(closed, 1);
    expect(reporter.enabled, isFalse);
  });
}

class _DropAll implements Transport {
  @override
  Future<SentryId?> send(SentryEnvelope envelope) async => null;
}
