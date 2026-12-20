import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/godot/godot_run_record.dart';
import 'package:party_host/src/godot/godot_run_store.dart';

const _at = '2026-12-19T10:00:00.000Z';
const _app = '$_at app v=1.0.17 build=42 os=iOS 26 model=iPad';
const _app18 = '$_at app v=1.0.18 build=43 os=iOS 26 model=iPad';

/// One line of private text the report must not show. Ids and user paths are covered by the filter's own tests
/// (godot_run_record_test.dart); the report sends every part through that one filter.
const _planted = 'Ada joined from 192.168.1.20 via https://example.test/room key deadbeefdeadbeefdeadbeefdeadbeef';

/// The planted private text, one raw value per kind.
const _rawValues = ['Ada', '192.168.1.20', 'https://example.test/room', 'deadbeefdeadbeefdeadbeefdeadbeef'];

const _onScreen = [
  GodotStep.launch,
  GodotStep.view,
  GodotStep.firstFrame,
  GodotStep.connected,
  GodotStep.ready,
  GodotStep.shown,
];

late Directory tmp;
late Directory dir;

GodotRunStore _store(String version) =>
    GodotRunStore(dir: dir, version: version, now: () => DateTime.utc(2026, 12, 19, 10));

void _write(String name, String text) {
  dir.createSync(recursive: true);
  File('${dir.path}/$name').writeAsStringSync(text);
}

void _play(GodotRunStore store, List<GodotStep> steps, {String? note}) {
  for (final step in steps) {
    store.step(step, note: step == GodotStep.launch ? note : null);
  }
}

/// Asserts that the report shows none of the planted private text and does show a placeholder for each kind.
void _expectClean(String? report) {
  expect(report, isNotNull);
  for (final raw in _rawValues) {
    expect(report, isNot(contains(raw)), reason: raw);
  }
  for (final placeholder in ['<name>', '<key>', '<address>']) {
    expect(report, contains(placeholder), reason: placeholder);
  }
}

void main() {
  setUp(() {
    tmp = Directory.systemTemp.createTempSync('godot_run_reports_');
    dir = Directory('${tmp.path}/godot');
  });

  tearDown(() {
    tmp.deleteSync(recursive: true);
  });

  test('with no run files, neither report is made', () {
    final store = _store('1.0.17');
    expect(store.problemReport(maxChars: 1000), isNull);
    expect(store.lastRunsReport(maxChars: 1000), isNull);
  });

  test('a bad run gives a problem report: its record, then the native lines, then the engine tail', () {
    _play(_store('1.0.17')..begin(_app), _onScreen);
    _write('native.log', 'native 1\n');
    _write('godot.log', 'engine 1\n');
    _store('1.0.17').begin(_app18);
    final report = _store('1.0.17').problemReport(maxChars: 100000);
    expect(report, startsWith('$_app\n$_at launch\n'));
    expect(report, endsWith('\nnative:\nnative 1\nengine 1'));
  });

  test('a run that finished has no problem report', () {
    _play(_store('1.0.17')..begin(_app), [GodotStep.launch, GodotStep.finish]);
    _store('1.0.17').begin(_app18);
    expect(_store('1.0.17').problemReport(maxChars: 100000), isNull);
  });

  test('the problem report holds no name, key, address or URL from any of the three files', () {
    _play(_store('1.0.17')..begin(_app), _onScreen, note: _planted);
    _write('native.log', '$_planted\n');
    _write('godot.log', '$_planted\n');
    _store('1.0.17').begin(_app18);
    _expectClean(_store('1.0.17').problemReport(maxChars: 100000, names: const ['Ada']));
  });

  test('the last-runs report holds no name, key, address or URL from the live or prev-1 files', () {
    final first = _store('1.0.17')..begin(_app);
    _play(first, [GodotStep.launch, GodotStep.finish], note: _planted);
    _write('native.log', '$_planted\n');
    _write('godot.log', '$_planted\n');
    final second = _store('1.0.17')..begin(_app18);
    _play(second, [GodotStep.launch], note: _planted);
    _write('native.log', '$_planted\n');
    _write('godot.log', '$_planted\n');
    final report = _store('1.0.17').lastRunsReport(maxChars: 100000, names: const ['Ada']);
    _expectClean(report);
    expect(report, contains('prev-1:'));
  });

  test('a problem report reads only the last 256 KB of the engine log', () {
    _play(_store('1.0.17')..begin(_app), _onScreen);
    _store('1.0.17').begin(_app18);
    // 10000 lines of 68 bytes each (67 characters and a newline): 680000 bytes in all.
    final lines = [for (var i = 0; i < 10000; i++) 'L${i.toString().padLeft(5, '0')} ${'x' * 60}'];
    _write('problem.godot.log', '${lines.join('\n')}\n');
    final report = _store('1.0.17').problemReport(maxChars: 1000000);
    expect(report, contains('L09999 '));
    expect(report, contains('L06145 '));
    expect(report, isNot(contains('L06144 ')));
  });

  test('the last-runs report reads only the last 256 KB of the live engine log', () {
    _store('1.0.17').begin(_app);
    final lines = [for (var i = 0; i < 10000; i++) 'L${i.toString().padLeft(5, '0')} ${'x' * 60}'];
    _write('godot.log', '${lines.join('\n')}\n');
    final report = _store('1.0.17').lastRunsReport(maxChars: 1000000);
    expect(report, contains('L09999 '));
    expect(report, contains('L06145 '));
    expect(report, isNot(contains('L06144 ')));
  });

  test('a long native log is cut to its newest lines, so the report stays inside its limit', () {
    _play(_store('1.0.17')..begin(_app), _onScreen);
    final lines = [for (var i = 0; i < 3000; i++) 'N${i.toString().padLeft(4, '0')} ${'x' * 60}'];
    _write('native.log', '${lines.join('\n')}\n');
    _write('godot.log', 'engine 1\n');
    _store('1.0.17').begin(_app18);
    final report = _store('1.0.17').problemReport(maxChars: 30000)!;
    expect(report.length, lessThanOrEqualTo(30000));
    expect(report, startsWith('$_app\n$_at launch\n'));
    expect(report, contains('\nnative:\nN'));
    expect(report, contains('N2999 '));
    expect(report, isNot(contains('N0000 ')));
    expect(report, endsWith('\nengine 1'));
  });

  test('an unreadable native file counts as absent: the report still comes, without the native part', () {
    _play(_store('1.0.17')..begin(_app), _onScreen);
    _store('1.0.17').begin(_app18);
    Directory('${dir.path}/problem.native.log').createSync();
    final store = _store('1.0.17');
    late String? report;
    expect(() => report = store.problemReport(maxChars: 100000), returnsNormally);
    expect(report, startsWith('$_app\n'));
    expect(report, isNot(contains('native:')));
  });
}
