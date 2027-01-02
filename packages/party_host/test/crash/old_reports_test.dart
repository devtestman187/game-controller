import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Reports an older version left on the device never go out after a yes to the
/// new words. The library is a stand-in that sends, at its start, what is
/// stored in its folder (`sentry` in the app's cache folder on Android).
void main() {
  late Directory cache;
  late List<String> sent;
  late FlutterExceptionHandler? savedOnError;

  setUp(() {
    SentryCrashReporter.forgetLibrary();
    savedOnError = FlutterError.onError;
    cache = Directory.systemTemp.createTempSync('old_reports');
    sent = [];
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    FlutterError.onError = savedOnError;
    CrashReports.use(const NoopCrashReporter());
    cache.deleteSync(recursive: true);
  });

  File store(String path) => File('${cache.path}/$path')
    ..createSync(recursive: true)
    ..writeAsStringSync('made up');

  List<String> stored() {
    final library = Directory('${cache.path}/sentry');
    if (!library.existsSync()) return [];
    return [for (final entry in library.listSync(recursive: true).whereType<File>()) entry.uri.pathSegments.last]
      ..sort();
  }

  /// One run of the app: what main does before its first screen.
  Future<CrashReporter> launch(SharedPreferences prefs, {Future<Directory> Function()? cacheFolder}) {
    SentryCrashReporter.forgetLibrary();
    final options = SentryFlutterOptions();
    final scope = Scope(options);
    return startCrashReporting(
      prefs: prefs,
      dsn: 'https://made-up@127.0.0.1/1',
      release: '1',
      environment: 'test',
      filesFolder: () async => cache,
      cacheFolder: cacheFolder ?? () async => cache,
      reporter: SentryCrashReporter(
        dsn: 'https://made-up@127.0.0.1/1',
        release: '1',
        environment: 'test',
        filesFolder: () async => cache,
        crashFilter: () async {},
        armFilter: () async {},
        nativeContexts: () async => {
          'contexts': <Object?, Object?>{
            'device': <Object?, Object?>{'model': 'Made Up 1'},
          },
        },
        start: (configure) async {
          sent.addAll(stored());
          await configure(options);
        },
        scope: (callback) async => callback(scope),
        close: () async {},
      ),
    );
  }

  /// The adult's yes, as the consent notifier carries it out.
  Future<void> sayYes(SharedPreferences prefs, CrashReporter reporter) async {
    await prefs.setBool(crashConsentKey, true);
    await reporter.enable();
  }

  Future<SharedPreferences> saved(Map<String, Object> values) async {
    SharedPreferences.setMockInitialValues(values);
    return SharedPreferences.getInstance();
  }

  for (final (name, values) in [
    ('yes', <String, Object>{'crashConsent': true}),
    ('no', <String, Object>{'crashConsent': false}),
    ('nothing', <String, Object>{}),
  ]) {
    test('the old words answered $name: stored reports are gone before the new yes sends', () async {
      store('sentry/0a1b/old.envelope');
      store('sentry/outbox/old-native.envelope');
      final other = store('pictures/kept.bin');
      final prefs = await saved(values);

      await sayYes(prefs, await launch(prefs));

      expect(sent, isEmpty);
      expect(other.existsSync(), isTrue);
    });
  }

  test('after a yes to the new words, a stored report goes out at the next start', () async {
    final prefs = await saved({});
    await sayYes(prefs, await launch(prefs));
    store('sentry/outbox/native.envelope');

    await launch(prefs);

    expect(sent, ['native.envelope']);
  });

  test('a device that had said yes to the new words keeps its stored reports', () async {
    store('sentry/outbox/native.envelope');
    final prefs = await saved({crashConsentKey: true});

    await launch(prefs);

    expect(sent, ['native.envelope']);
  });

  test('they are thrown away once', () async {
    final prefs = await saved({});
    await launch(prefs);
    final later = store('sentry/outbox/later.envelope');

    await launch(prefs);

    expect(later.existsSync(), isTrue);
  });

  test('when they cannot be thrown away, nothing is sent until a later start has done it', () async {
    store('sentry/outbox/old.envelope');
    final prefs = await saved({'crashConsent': true});

    await sayYes(prefs, await launch(prefs, cacheFolder: () async => throw const FileSystemException('made up')));
    expect(sent, isEmpty);

    final next = await launch(prefs);
    expect(sent, isEmpty);
    expect(next.enabled, isTrue);
  });

  test('an iPhone keeps its cache folder as it is', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final file = store('sentry/outbox/old.envelope');
    final prefs = await saved({});

    await launch(prefs);

    expect(file.existsSync(), isTrue);
  });
}
