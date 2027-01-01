// The app's side of "Data sharing": for the new game the crash reporter is off until the game's answers file says
// yes, the game gets the app's facts in from_app.json, and its errors are passed on only with that yes.
import 'dart:convert';
import 'dart:io';

import 'package:controller/main.dart';
import 'package:controller/src/device_status.dart';
import 'package:controller/src/new_game/app_link.dart';
import 'package:controller/src/new_game/game_door.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:godot_host/new_game.dart';
import 'package:party_host/party_host.dart' as party;
import 'package:party_host/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _yes = '{"version":1,"crash":"yes"}';
const _no = '{"version":1,"crash":"no"}';

class _Surface implements NewGameSurface {
  _Surface({this.old = false, this.draws = true});

  final bool old;
  final bool draws;
  void Function()? onOpen;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    switch (invocation.memberName) {
      case #opensOldGame:
        return Future<bool>.value(old);
      case #cover:
        return Future<bool>.value(true);
      case #open:
        onOpen?.call();
        return Future<GameStart>.value(draws ? GameStart.started : GameStart.failed);
      case #drawn:
        return Future<bool>.value(true);
      default:
        return Future<void>.value();
    }
  }
}

void main() {
  late Directory folder;
  late FakeCrashReporter reporter;
  late List<String> log;
  late bool inFront;
  late bool oldYes;
  late DeviceStatus? status;
  late Future<Directory> Function() find;
  late List<AppLink> links;

  File file(String name) => File('${folder.path}/$name');

  AppLink link({String dsn = 'made-up-dsn', String project = 'made-up-project', String key = 'made-up-key'}) {
    final made = AppLink(
      folder: () => find(),
      facts: () async => const AppFacts(
        kind: 'phone',
        model: 'Made Up 1',
        os: '99.1',
        screen: '2000x900',
        id: '00112233445566778899aabbccddeeff',
      ),
      status: () async => status,
      reporter: () => reporter,
      oldYes: () => oldYes,
      log: log.add,
      inFront: () => inFront,
      dsn: dsn,
      project: project,
      apiKey: key,
      version: '9.8.7',
      build: '654',
    );
    links.add(made);
    return made;
  }

  /// A widget test that stops its links before the binding looks for timers left running.
  void linkTest(String name, Future<void> Function(WidgetTester tester) body) {
    testWidgets(name, (tester) async {
      await body(tester);
      for (final made in links) {
        made.stop();
      }
    });
  }

  /// [seconds] pass in steps of two, the link's own beat.
  Future<void> wait(WidgetTester tester, int seconds) async {
    for (var i = 0; i < seconds; i += 2) {
      await tester.pump(const Duration(seconds: 2));
    }
  }

  setUp(() {
    folder = Directory.systemTemp.createTempSync('link');
    reporter = FakeCrashReporter();
    party.CrashReports.use(reporter);
    log = [];
    links = [];
    inFront = true;
    oldYes = true;
    status = const DeviceStatus(battery: 0.42, charging: true, thermal: 'fair', lowPower: true);
    find = () async => folder;
  });

  tearDown(() {
    party.CrashReports.use(const party.NoopCrashReporter());
    folder.deleteSync(recursive: true);
  });

  linkTest('at the start-up a phone that opens the new game stays off, whatever the old answer', (tester) async {
    SharedPreferences.setMockInitialValues({party.crashConsentKey: true});
    final prefs = await SharedPreferences.getInstance();
    final flutterError = FlutterError.onError;
    final platformError = tester.binding.platformDispatcher.onError;

    await consentAtStartup(prefs, opensNewGame: true, reporter: reporter, dsn: 'made-up-dsn');
    expect(reporter.enabled, isFalse);
    await consentAtStartup(prefs, opensNewGame: false, reporter: reporter, dsn: 'made-up-dsn');
    expect(reporter.enabled, isTrue);

    FlutterError.onError = flutterError;
    tester.binding.platformDispatcher.onError = platformError;
  });

  linkTest('old yes and no new answer: off when the new game opens', (tester) async {
    await reporter.enable();
    await link().start();
    expect(reporter.enabled, isFalse);
  });

  linkTest('yes, no, yes in the file turns the reporter on and off as the game plays', (tester) async {
    await link().start();
    file('data_sharing.json').writeAsStringSync(_yes);
    await wait(tester, 2);
    expect(reporter.enabled, isTrue);
    file('data_sharing.json').writeAsStringSync(_no);
    await wait(tester, 2);
    expect(reporter.enabled, isFalse);
    file('data_sharing.json').writeAsStringSync(_yes);
    await wait(tester, 2);
    expect(reporter.enabled, isTrue);
    file('data_sharing.json').deleteSync();
    await wait(tester, 2);
    expect(reporter.enabled, isFalse);
  });

  linkTest('a yes already saved is on before the start is over', (tester) async {
    file('data_sharing.json').writeAsStringSync(_yes);
    await link().start();
    expect(reporter.enabled, isTrue);
  });

  linkTest('a damaged or half file, or one of another version, is no yes', (tester) async {
    await link().start();
    for (final bad in [
      '{"version":1,"crash":"yes"',
      '{"crash":"yes"}',
      '{"version":2,"crash":"yes"}',
      '{"version":1,"crash":true}',
      '{"version":1,"stats":"yes"}',
      '["yes"]',
      '{"version":1,"crash":"yes"}\n',
      '',
    ]) {
      file('data_sharing.json').writeAsStringSync(_yes);
      await wait(tester, 2);
      expect(reporter.enabled, isTrue, reason: 'on again before $bad');
      file('data_sharing.json').writeAsStringSync(bad);
      await wait(tester, 2);
      expect(reporter.enabled, isFalse, reason: bad);
    }
  });

  linkTest('the second file is newer and wins; a broken one means not answered', (tester) async {
    await link().start();
    file('data_sharing.json').writeAsStringSync(_no);
    file('data_sharing.json.new').writeAsStringSync(_yes);
    await wait(tester, 2);
    expect(reporter.enabled, isTrue);
    file('data_sharing.json').writeAsStringSync(_yes);
    file('data_sharing.json.new').writeAsStringSync(_no);
    await wait(tester, 2);
    expect(reporter.enabled, isFalse);
    file('data_sharing.json.new').writeAsStringSync('{"version":1,');
    await wait(tester, 2);
    expect(reporter.enabled, isFalse);
  });

  linkTest('from_app.json holds the facts, and battery and heat again once a minute in front', (tester) async {
    await link().start();
    Object? read() => jsonDecode(file('from_app.json').readAsStringSync());
    Map<String, Object?> want(Map<String, Object?> battery) => {
      'version': 1,
      'project': 'made-up-project',
      'key': 'made-up-key',
      'device': {'kind': 'phone', 'model': 'Made Up 1', 'os': '99.1', 'screen': '2000x900'},
      'app': {'version': '9.8.7', 'build': '654'},
      'id': '00112233445566778899aabbccddeeff',
      'can_crash': true,
      'battery': battery,
    };
    final first = want({'level': 42, 'charging': true, 'low_power': true, 'heat': 'fair'});
    expect(read(), first);
    expect(folder.listSync().map((e) => e.uri.pathSegments.last), ['from_app.json'], reason: 'written whole');

    status = const DeviceStatus(battery: 0.4);
    await wait(tester, 58);
    expect(read(), first);
    await wait(tester, 2);
    expect(read(), want({'level': 40, 'charging': false, 'low_power': false}));

    status = const DeviceStatus(battery: 0.1);
    inFront = false;
    await wait(tester, 120);
    expect(read(), want({'level': 40, 'charging': false, 'low_power': false}));
  });

  linkTest('no DSN: the game hears it cannot crash; what is unknown is left out', (tester) async {
    status = null;
    await link(dsn: '', project: '', key: '').start();
    final held = jsonDecode(file('from_app.json').readAsStringSync()) as Map<String, Object?>;
    expect(held['can_crash'], isFalse);
    expect(held.keys, isNot(anyOf(contains('project'), contains('key'), contains('battery'))));
  });

  const errors =
      '{"text":"bad thing","script":"res://a.gd","line":7}\n'
      'not json\n'
      '{"text":"half\n'
      '{"text":"other","script":"res://b.gd","line":9}\n';

  linkTest('with a yes the game errors are passed on and the file emptied', (tester) async {
    await link().start();
    file('data_sharing.json').writeAsStringSync(_yes);
    file('errors.jsonl').writeAsStringSync(errors);
    await wait(tester, 2);
    expect(reporter.captures.map((c) => '${c.error}'), ['bad thing (res://a.gd:7)', 'other (res://b.gd:9)']);
    expect(reporter.captures.map((c) => c.where), ['new game', 'new game']);
    expect(file('errors.jsonl').readAsStringSync(), isEmpty);
    await wait(tester, 2);
    expect(reporter.captures, hasLength(2));
  });

  linkTest('with no yes the file is emptied and nothing sent', (tester) async {
    // A reporter left on by anything else must still hear nothing from the game.
    await link().start();
    file('errors.jsonl').writeAsStringSync(errors);
    await reporter.enable();
    await wait(tester, 2);
    expect(reporter.captures, isEmpty);
    expect(file('errors.jsonl').readAsStringSync(), isEmpty);
  });

  linkTest('back on the old game the file is no longer heard', (tester) async {
    for (final answer in [true, false]) {
      oldYes = !answer;
      final made = link();
      file('data_sharing.json').writeAsStringSync(answer ? _yes : _no);
      await made.start();
      await made.oldGame();
      expect(reporter.enabled, answer);
      file('data_sharing.json').writeAsStringSync(answer ? _no : _yes);
      await wait(tester, 4);
      expect(reporter.enabled, answer);
    }
  });

  /// Opens the old game with the reporter the wrong way round, so that the old game has to set it.
  Future<void> expectOldGame({required bool old, required bool on, required String reason}) async {
    oldYes = old;
    await (on ? reporter.disable() : reporter.enable());
    await link().oldGame();
    expect(reporter.enabled, on, reason: reason);
  }

  linkTest('old game: a no given in the new game stays a no', (tester) async {
    file('data_sharing.json').writeAsStringSync(_no);
    await expectOldGame(old: true, on: false, reason: 'file no, old yes');
  });

  linkTest('old game: a yes given in the new game is on', (tester) async {
    file('data_sharing.json').writeAsStringSync(_yes);
    await expectOldGame(old: false, on: true, reason: 'file yes, old no');
  });

  linkTest('old game: with no crash answer in the new game the old answer holds', (tester) async {
    for (final old in [true, false]) {
      await expectOldGame(old: old, on: old, reason: 'no file');
    }
    for (final notAsked in ['{"version":1}', '{"version":1,"stats":"no"}', '{"version":1,"crash":""}']) {
      file('data_sharing.json').writeAsStringSync(notAsked);
      for (final old in [true, false]) {
        await expectOldGame(old: old, on: old, reason: notAsked);
      }
    }
  });

  linkTest('old game: a file that cannot be read for sure is off', (tester) async {
    for (final bad in [
      '',
      '{"version":1,"crash":"no"',
      '{"version":2,"crash":"yes"}',
      '{"crash":"yes"}',
      '{"version":1,"crash":true}',
      '{"version":1,"crash":"maybe"}',
      '["no"]',
      '{"version":1}\n',
    ]) {
      file('data_sharing.json').writeAsStringSync(bad);
      await expectOldGame(old: true, on: false, reason: bad);
    }
    file('data_sharing.json').writeAsStringSync(_yes);
    file('data_sharing.json.new').writeAsStringSync('{"version":1,');
    await expectOldGame(old: true, on: false, reason: 'a broken second file');
    file('data_sharing.json').deleteSync();
    file('data_sharing.json.new').deleteSync();
    Directory('${folder.path}/data_sharing.json').createSync();
    await expectOldGame(old: true, on: false, reason: 'a folder in the file\'s place');
  });

  linkTest('old game: with no folder it is off', (tester) async {
    find = () async => throw const FileSystemException('none');
    await expectOldGame(old: true, on: false, reason: 'no folder');
  });

  linkTest('the old game with no DSN stays off', (tester) async {
    await link(dsn: '').oldGame();
    expect(reporter.enableCount, 0);
  });

  linkTest('a folder that cannot be used gets one line in the run log after 30 s in front', (tester) async {
    find = () async => throw const FileSystemException('none');
    await link().start();
    await wait(tester, 28);
    expect(log, isEmpty);
    await wait(tester, 2);
    expect(log, hasLength(1));
    await wait(tester, 60);
    expect(log, hasLength(1));
  });

  linkTest('the door: the file is there before the game opens, and stays off the old answer', (tester) async {
    final surface = _Surface();
    String? atOpen;
    surface.onOpen = () => atOpen = file('from_app.json').existsSync() ? 'written' : 'missing';
    await reporter.enable();
    final door = GameDoor(surface, link: link(), pauseHangWatch: () async {}, resumeHangWatch: () async {});
    expect(await door.open(), DoorEnd.newGame);
    expect(atOpen, 'written');
    expect(reporter.enabled, isFalse);
  });

  linkTest('the door: an old game, asked for or after a failed start, keeps its own answer', (tester) async {
    for (final (surface, end) in [
      (_Surface(old: true), DoorEnd.oldGame),
      (_Surface(draws: false), DoorEnd.notStarted),
    ]) {
      await reporter.disable();
      final door = GameDoor(surface, link: link(), pauseHangWatch: () async {}, resumeHangWatch: () async {});
      expect(await door.open(), end);
      expect(reporter.enabled, isTrue, reason: '$end');
    }
  });
}
