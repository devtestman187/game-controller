import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/godot/godot_run_record.dart';
import 'package:party_host/src/godot/godot_run_store.dart';

const _at = '2026-12-19T10:00:00.000Z';
const _app = '$_at app v=1.0.17 build=42 os=iOS 26 model=iPad';
const _app18 = '$_at app v=1.0.18 build=43 os=iOS 26 model=iPad';

late Directory tmp;
late Directory dir;

GodotRunStore _store(String version, {Directory? folder}) =>
    GodotRunStore(dir: folder ?? dir, version: version, now: () => DateTime.utc(2026, 12, 19, 10));

String _read(String name) => File('${dir.path}/$name').readAsStringSync();

void _play(GodotRunStore store, List<GodotStep> steps) {
  for (final step in steps) {
    store.step(step);
  }
}

const _onScreen = [
  GodotStep.launch,
  GodotStep.view,
  GodotStep.firstFrame,
  GodotStep.connected,
  GodotStep.ready,
  GodotStep.shown,
];

void main() {
  setUp(() {
    tmp = Directory.systemTemp.createTempSync('godot_run_store_');
    dir = Directory('${tmp.path}/godot');
  });

  tearDown(() {
    tmp.deleteSync(recursive: true);
  });

  test('a first run has no block, is allowed and has no last problem', () {
    final store = _store('1.0.17')..begin(_app);
    expect(store.allowed, isTrue);
    expect(store.lastProblem, isNull);
    expect(_read('current.log'), '$_app\n');
  });

  test('a run that finished leaves no block', () {
    _play(_store('1.0.17')..begin(_app), [..._onScreen, GodotStep.hidden, GodotStep.finish]);
    final next = _store('1.0.17')..begin(_app);
    expect(next.allowed, isTrue);
    expect(next.lastProblem, isNull);
    expect(File('${dir.path}/block.json').existsSync(), isFalse);
  });

  test('a run that ended while shown blocks its version and keeps its lines as the last problem', () {
    _play(_store('1.0.17')..begin(_app), _onScreen);
    final next = _store('1.0.17')..begin(_app);
    expect(next.allowed, isFalse);
    final block = GodotBlock.fromJson(_read('block.json'));
    expect(block?.version, '1.0.17');
    expect(block?.at, _at);
    expect(block?.reason, isNotEmpty);
    expect(next.lastProblem, containsAll([_app, '$_at launch', '$_at shown']));
  });

  test('a run that ended in the background leaves no block', () {
    _play(_store('1.0.17')..begin(_app), [..._onScreen, GodotStep.background]);
    final next = _store('1.0.17')..begin(_app);
    expect(next.allowed, isTrue);
    expect(next.lastProblem, isNull);
    expect(File('${dir.path}/block.json').existsSync(), isFalse);
  });

  test('a store of a new version on the same folder lifts the block; the old version stays refused', () {
    _play(_store('1.0.17')..begin(_app), [GodotStep.launch, GodotStep.shown]);
    final newer = _store('1.0.18')..begin(_app18);
    expect(newer.allowed, isTrue);
    expect(_store('1.0.17').allowed, isFalse);
    expect(GodotBlock.fromJson(_read('block.json'))?.version, '1.0.17');
  });

  test('a broken block file is no block and never throws', () {
    _store('1.0.17').begin(_app);
    File('${dir.path}/block.json').writeAsStringSync('not json {');
    final store = _store('1.0.17');
    expect(() => store.begin(_app), returnsNormally);
    expect(store.allowed, isTrue);
  });

  test('a folder that cannot be made is allowed, records nothing and never throws', () {
    final blocker = File('${tmp.path}/blocker')..writeAsStringSync('x');
    final store = _store('1.0.17', folder: Directory('${blocker.path}/godot'));
    expect(() => store.begin(_app), returnsNormally);
    expect(() => store.step(GodotStep.launch, note: 'a note'), returnsNormally);
    expect(store.allowed, isTrue);
    expect(store.lastProblem, isNull);
    expect(() => store.allowAgain(), returnsNormally);
  });

  test('four runs keep three records: the newest, and the two before it', () {
    for (var n = 1; n <= 4; n++) {
      _store('1.0.17').begin('$_at app v=1.0.17 build=$n os=iOS 26 model=iPad');
    }
    final names = dir.listSync().whereType<File>().map((file) => file.path.split(RegExp(r'[\\/]')).last).toSet();
    expect(names, {'current.log', 'prev-1.log', 'prev-2.log'});
    expect(_read('current.log'), contains('build=4'));
    expect(_read('prev-1.log'), contains('build=3'));
    expect(_read('prev-2.log'), contains('build=2'));
    for (final name in names) {
      expect(_read(name), isNot(contains('build=1')), reason: name);
    }
  });

  test('a half-written last line is skipped and the verdict uses the good lines', () {
    _play(_store('1.0.17')..begin(_app), [GodotStep.launch, GodotStep.shown]);
    File('${dir.path}/current.log').writeAsStringSync('$_at sh', mode: FileMode.append);
    final next = _store('1.0.17');
    expect(() => next.begin(_app), returnsNormally);
    expect(next.allowed, isFalse);
    expect(next.lastProblem, contains('$_at shown'));
  });

  test('each step is on disk before step returns, with the note cleaned to one line of at most 200 characters', () {
    final store = _store('1.0.17')..begin(_app);
    store.step(GodotStep.launch);
    expect(_read('current.log'), '$_app\n$_at launch\n');
    store.step(GodotStep.problem, note: 'port taken\nsecond line');
    store.step(GodotStep.heat, note: '   ');
    store.step(GodotStep.problem, note: 'x' * 250);
    expect(
      _read('current.log'),
      '$_app\n'
      '$_at launch\n'
      '$_at problem port taken second line\n'
      '$_at heat\n'
      '$_at problem ${'x' * 200}\n',
    );
  });

  test('allowAgain removes the block', () {
    _play(_store('1.0.17')..begin(_app), _onScreen);
    final store = _store('1.0.17')..begin(_app);
    expect(store.allowed, isFalse);
    store.allowAgain();
    expect(store.allowed, isTrue);
    expect(File('${dir.path}/block.json').existsSync(), isFalse);
  });
}
