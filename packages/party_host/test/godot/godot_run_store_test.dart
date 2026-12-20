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

  group('a run that ended while preparing 3D (iOS loading screen)', () {
    test('one death while preparing allows the version and keeps its lines', () {
      _play(_store('1.0.17')..begin(_app), [GodotStep.prepare]);
      final next = _store('1.0.17')..begin(_app);
      expect(next.allowed, isTrue);
      expect(next.lastProblem, containsAll([_app, '$_at prepare']));
    });

    test('two deaths in a row while preparing block the version', () {
      _play(_store('1.0.17')..begin(_app), [GodotStep.prepare]);
      _play(_store('1.0.17')..begin(_app), [GodotStep.prepare]);
      final next = _store('1.0.17')..begin(_app);
      expect(next.allowed, isFalse);
      expect(GodotBlock.fromJson(_read('block.json'))?.version, '1.0.17');
    });

    test('a death, a prepared run, then a death allows again', () {
      _play(_store('1.0.17')..begin(_app), [GodotStep.prepare]);
      _play(_store('1.0.17')..begin(_app), [GodotStep.prepare, GodotStep.prepared, GodotStep.hidden, GodotStep.finish]);
      _play(_store('1.0.17')..begin(_app), [GodotStep.prepare]);
      final next = _store('1.0.17')..begin(_app);
      expect(next.allowed, isTrue);
    });

    test('a death, a 2D-only run, then a death blocks', () {
      _play(_store('1.0.17')..begin(_app), [GodotStep.prepare]);
      _play(_store('1.0.17')..begin(_app), [GodotStep.launch, GodotStep.hidden, GodotStep.finish]);
      _play(_store('1.0.17')..begin(_app), [GodotStep.prepare]);
      final next = _store('1.0.17')..begin(_app);
      expect(next.allowed, isFalse);
    });

    test('a death of another version counts as none', () {
      _play(_store('1.0.17')..begin(_app), [GodotStep.prepare]);
      _play(_store('1.0.18')..begin(_app18), [GodotStep.prepare]);
      final next = _store('1.0.18')..begin(_app18);
      expect(next.allowed, isTrue);
    });

    test('an unreadable count file counts as none', () {
      final judged = _store('1.0.17')..begin(_app);
      _play(judged, [GodotStep.prepare]);
      final afterDeath = _store('1.0.17')..begin(_app);
      expect(afterDeath.allowed, isTrue);
      File('${dir.path}/prepare.json').writeAsStringSync('{not json');
      _play(afterDeath, [GodotStep.prepare]);
      final next = _store('1.0.17')..begin(_app);
      expect(next.allowed, isTrue);
    });

    test('allowAgain clears the count, so the next death allows again', () {
      _play(_store('1.0.17')..begin(_app), [GodotStep.prepare]);
      _play(_store('1.0.17')..begin(_app), [GodotStep.prepare]);
      final blocked = _store('1.0.17')..begin(_app);
      expect(blocked.allowed, isFalse);
      blocked.allowAgain();
      expect(File('${dir.path}/prepare.json').existsSync(), isFalse);
      _play(blocked, [GodotStep.prepare]);
      final next = _store('1.0.17')..begin(_app);
      expect(next.allowed, isTrue);
    });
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

  test('a hidden note with stats is written as one line and reads back unchanged', () {
    final store = _store('1.0.17')..begin(_app);
    store.step(GodotStep.launch);
    store.step(GodotStep.hidden, note: 'stats 2 fps 59 p95 17.2 draws 231');
    const line = '$_at hidden stats 2 fps 59 p95 17.2 draws 231';
    expect(_read('current.log'), '$_app\n$_at launch\n$line\n');
    expect(GodotRecordLine.parse(line)?.note, 'stats 2 fps 59 p95 17.2 draws 231');
    expect(GodotRecordLine.parse(line)?.toLine(), line);
    expect(filterReport(line), line);
  });

  test('allowAgain removes the block', () {
    _play(_store('1.0.17')..begin(_app), _onScreen);
    final store = _store('1.0.17')..begin(_app);
    expect(store.allowed, isFalse);
    store.allowAgain();
    expect(store.allowed, isTrue);
    expect(File('${dir.path}/block.json').existsSync(), isFalse);
  });

  test('begin moves the native and engine logs back with current.log: prev-1 becomes prev-2', () {
    _play(_store('1.0.17')..begin(_app), [GodotStep.launch, GodotStep.finish]);
    _write('native.log', 'native 1\n');
    _write('godot.log', 'engine 1\n');
    _store('1.0.17').begin(_app);
    expect(_read('prev-1.native.log'), 'native 1\n');
    expect(_read('prev-1.godot.log'), 'engine 1\n');
    expect(_exists('native.log'), isFalse);
    expect(_exists('godot.log'), isFalse);
    _write('native.log', 'native 2\n');
    _write('godot.log', 'engine 2\n');
    _store('1.0.17').begin(_app);
    expect(_read('prev-1.native.log'), 'native 2\n');
    expect(_read('prev-2.native.log'), 'native 1\n');
    expect(_read('prev-1.godot.log'), 'engine 2\n');
    expect(_read('prev-2.godot.log'), 'engine 1\n');
    expect(_exists('native.log'), isFalse);
    expect(_exists('godot.log'), isFalse);
  });

  test('a missing native log does not stop the engine log move, the rotation or the new current.log', () {
    _play(_store('1.0.17')..begin(_app), [GodotStep.launch, GodotStep.finish]);
    _write('godot.log', 'engine 1\n');
    expect(() => _store('1.0.17').begin(_app18), returnsNormally);
    expect(_read('prev-1.godot.log'), 'engine 1\n');
    expect(_exists('prev-1.native.log'), isFalse);
    expect(_read('prev-1.log'), contains('finish'));
    expect(_read('current.log'), '$_app18\n');
  });

  test('a native log whose move fails is still not live, and the other moves and the new current.log go on', () {
    _play(_store('1.0.17')..begin(_app), [GodotStep.launch, GodotStep.finish]);
    _write('native.log', 'native 1\n');
    _write('godot.log', 'engine 1\n');
    Directory('${dir.path}/prev-1.native.log').createSync();
    expect(() => _store('1.0.17').begin(_app18), returnsNormally);
    expect(_read('prev-1.godot.log'), 'engine 1\n');
    expect(_exists('native.log'), isFalse);
    expect(_read('prev-1.log'), contains('finish'));
    expect(_read('current.log'), '$_app18\n');
  });

  test('no live native or engine log survives begin, even without a current.log', () {
    _write('native.log', 'stray\n');
    _write('godot.log', 'stray\n');
    _store('1.0.17').begin(_app);
    expect(_exists('native.log'), isFalse);
    expect(_exists('godot.log'), isFalse);
    expect(_exists('prev-1.native.log'), isFalse);
    expect(_exists('prev-1.godot.log'), isFalse);
  });

  test('a bad run keeps at most the last 256 KB of its native log, cut at a line start', () {
    _play(_store('1.0.17')..begin(_app), _onScreen);
    // 10000 lines of 68 bytes each (67 characters and a newline): 680000 bytes in all.
    final lines = [for (var i = 0; i < 10000; i++) 'L${i.toString().padLeft(5, '0')} ${'x' * 60}'];
    _write('native.log', '${lines.join('\n')}\n');
    _write('godot.log', 'engine\n');
    _store('1.0.17').begin(_app18);
    // The last 262144 bytes start at offset 417856, inside line 6144; the cut moves to line 6145 at 417860.
    final kept = _read('problem.native.log');
    expect(kept.length, 262140);
    expect(kept.split('\n').first, 'L06145 ${'x' * 60}');
    expect(kept.endsWith('L09999 ${'x' * 60}\n'), isTrue);
    expect(_read('problem.godot.log'), 'engine\n');
  });

  test('a later bad run replaces the problem logs of an earlier one, and deletes the engine one when it has none', () {
    _play(_store('1.0.17')..begin(_app), _onScreen);
    _write('native.log', 'old native\n');
    _write('godot.log', 'old engine\n');
    final second = _store('1.0.17')..begin(_app18);
    expect(_read('problem.native.log'), 'old native\n');
    expect(_read('problem.godot.log'), 'old engine\n');
    _play(second, _onScreen);
    _write('native.log', 'new native\n');
    _store('1.0.17').begin(_app18);
    expect(_read('problem.native.log'), 'new native\n');
    expect(_exists('problem.godot.log'), isFalse);
  });
}

bool _exists(String name) => File('${dir.path}/$name').existsSync();

void _write(String name, String text) {
  dir.createSync(recursive: true);
  File('${dir.path}/$name').writeAsStringSync(text);
}
