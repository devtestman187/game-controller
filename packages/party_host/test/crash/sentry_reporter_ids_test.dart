import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/crash/sentry_reporter.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

/// No id of the installation goes into a report, including the ones the
/// library's native code makes. No library is started here.
void main() {
  late Directory folder;
  late File installation;
  late SentryFlutterOptions options;
  late Scope scope;
  late List<String> calls;

  /// What the installation file held when the start was called.
  String? heldAtStart;

  setUp(() {
    folder = Directory.systemTemp.createTempSync('crash_ids');
    installation = File('${folder.path}/INSTALLATION');
    options = SentryFlutterOptions();
    scope = Scope(options);
    calls = [];
    heldAtStart = null;
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    folder.deleteSync(recursive: true);
  });

  SentryCrashReporter reporterWith(Future<Directory> Function()? filesFolder, {int? failsAt}) {
    var scopes = 0;
    return SentryCrashReporter(
      dsn: 'https://made-up@127.0.0.1/1',
      release: '1.2.3',
      environment: 'debug',
      filesFolder: filesFolder,
      start: (configure) async {
        calls.add('start');
        if (installation.existsSync()) heldAtStart = installation.readAsStringSync();
        await configure(options);
      },
      scope: (callback) async {
        calls.add('scope');
        if (++scopes == failsAt) throw StateError('made up');
        await callback(scope);
      },
      close: () async => calls.add('close'),
    );
  }

  group('Android', () {
    setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.android);

    test('the installation file holds the common user before the start', () async {
      await reporterWith(() async => folder).enable();
      expect(heldAtStart, 'player');
    });

    test('an older random id is written over', () async {
      installation.writeAsStringSync('0f8fad5b-d9cb-469f-a165-70867728950e');
      await reporterWith(() async => folder).enable();
      expect(heldAtStart, 'player');
    });

    test('no start when the file cannot be written', () async {
      // A directory in the file's place.
      Directory(installation.path).createSync();
      final reporter = reporterWith(() async => folder);
      await expectLater(reporter.enable(), throwsA(isA<FileSystemException>()));
      expect(calls, isEmpty);
      expect(reporter.enabled, isFalse);
    });

    test('no start when the folder cannot be had', () async {
      final reporter = reporterWith(() async => throw StateError('made up'));
      await expectLater(reporter.enable(), throwsStateError);
      expect(calls, isEmpty);
      expect(reporter.enabled, isFalse);
    });

    test('no start when no folder was handed in', () async {
      final reporter = reporterWith(null);
      await expectLater(reporter.enable(), throwsStateError);
      expect(calls, isEmpty);
      expect(reporter.enabled, isFalse);
    });

    test('the app context is left alone', () async {
      await reporterWith(() async => folder).enable();
      expect(scope.contexts['app'], isNull);
    });
  });

  for (final platform in [TargetPlatform.iOS, TargetPlatform.windows]) {
    test('nothing is written on ${platform.name}', () async {
      debugDefaultTargetPlatformOverride = platform;
      final reporter = reporterWith(() async => folder);
      await reporter.enable();
      expect(reporter.enabled, isTrue);
      expect(folder.listSync(), isEmpty);
    });
  }

  group('iPhone and iPad', () {
    setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.iOS);

    test('the app context holds only the version, set after the start', () async {
      await reporterWith(null).enable();
      expect(calls.first, 'start');
      expect((scope.contexts['app'] as SentryApp?)?.toJson(), {'app_version': '1.2.3'});
    });

    test('a library that cannot take the app context is closed again', () async {
      // The user is the first thing set on the scope, the app context the second.
      final reporter = reporterWith(null, failsAt: 2);
      await expectLater(reporter.enable(), throwsStateError);
      expect(calls.last, 'close');
      expect(reporter.enabled, isFalse);
    });
  });
}
