import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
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

  SentryCrashReporter reporterWith(
    Future<Directory> Function()? filesFolder, {
    int? failsAt,
    Future<void> Function()? crashFilter,
  }) {
    var scopes = 0;
    return SentryCrashReporter(
      dsn: 'https://made-up@127.0.0.1/1',
      release: '1.2.3',
      environment: 'debug',
      filesFolder: filesFolder,
      crashFilter: crashFilter ?? () async => calls.add('filter'),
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

    test('the report filter is put in before the start', () async {
      await reporterWith(() async => folder).enable();
      expect(calls.take(2), ['filter', 'start']);
    });

    test('no start when the filter cannot be put in', () async {
      final reporter = reporterWith(() async => folder, crashFilter: () async => throw StateError('made up'));
      await expectLater(reporter.enable(), throwsStateError);
      expect(calls, isEmpty);
      expect(reporter.enabled, isFalse);
    });

    test('the filter is asked for on the channel the apps answer', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      const channel = MethodChannel('com.thumbparty/crash_filter');
      final methods = <String>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        methods.add(call.method);
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final reporter = SentryCrashReporter(
        dsn: 'https://made-up@127.0.0.1/1',
        release: '1.2.3',
        environment: 'debug',
        filesFolder: () async => folder,
        start: (configure) async => configure(options),
        scope: (callback) async => callback(scope),
      );
      await reporter.enable();
      expect(methods, ['install']);
    });

    test('a breadcrumb outside the list is not kept at all', () async {
      await reporterWith(() async => folder).enable();
      final keep = options.beforeBreadcrumb!;
      expect(keep(Breadcrumb(category: 'network.event'), Hint()), isNull);
      expect(keep(Breadcrumb(category: 'app.lifecycle', data: {'state': 'background'}), Hint()), isNotNull);
    });

    test('a Dart report leaves without the boot time and the culture block', () async {
      await reporterWith(() async => folder).enable();
      final event = SentryEvent()
        ..contexts.device = SentryDevice(model: 'Made Up 1', bootTime: DateTime.utc(2027))
        ..contexts.culture = SentryCulture(locale: 'en');
      final sent = await options.beforeSend!(event, Hint());
      expect(sent!.contexts.device!.toJson(), {'model': 'Made Up 1'});
      expect(sent.contexts.culture, isNull);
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
      expect(calls, isNot(contains('filter')));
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
