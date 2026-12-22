// The recorded races the GDScript rules are proved against. A plain run records
// every case again and compares it with newgame/tests/traces/. Set
// RALLY_TRACE_WRITE=1 to write the files instead. The format is described in
// rally_trace_support.dart.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'rally_trace_cases.dart';
import 'rally_trace_compare.dart';
import 'rally_trace_support.dart';

// What the replays need to see at least once, over all the traces.
const _wanted = {
  'cars:1', 'cars:8', 'help:off', 'help:light', 'help:strong', //
  'item:pad', 'item:bolt', 'item:shield', 'item:puddle', 'item:cone',
  'boost:1', 'boost:2', 'rabbit', 'catchUp', 'lastCallStart',
  'end:lastCall', 'end:hardStop', 'end:allFinished',
};

// The repository rule for all the traces together.
const _maxTotalBytes = 6 * 1024 * 1024;

List<File> _committed() {
  final dir = Directory(traceDirectory);
  if (!dir.existsSync()) return [];
  return [
    for (final f in dir.listSync().whereType<File>())
      if (f.path.endsWith('.json')) f,
  ];
}

String _name(File f) => f.uri.pathSegments.last.replaceAll('.json', '');

Map<String, Object?> _read(File f) => jsonDecode(f.readAsStringSync()) as Map<String, Object?>;

// Every case recorded now, after writing the files if that was asked for.
Map<String, Map<String, Object?>> _recordAll() {
  // Through JSON, so a fresh trace has the same types as a committed one.
  final fresh = {for (final c in traceCases) c.name: jsonDecode(encodeTrace(recordTrace(c))) as Map<String, Object?>};
  if ((Platform.environment['RALLY_TRACE_WRITE'] ?? '').isNotEmpty) {
    Directory(traceDirectory).createSync(recursive: true);
    for (final e in fresh.entries) {
      File('$traceDirectory/${e.key}.json').writeAsStringSync(encodeTrace(e.value));
    }
  }
  return fresh;
}

void main() {
  final fresh = <String, Map<String, Object?>>{};
  setUpAll(() => fresh.addAll(_recordAll()));
  _committedTraceTests(fresh);
  _recordingTests(fresh);
  group('traceDiff', _diffTests);
}

void _committedTraceTests(Map<String, Map<String, Object?>> fresh) {
  test('the committed traces are exactly the cases, none missing or extra', () {
    expect(_committed().map(_name).toSet(), {for (final c in traceCases) c.name});
  });

  test('each committed trace matches a fresh recording', () {
    final files = _committed();
    expect(files, isNotEmpty);
    for (final f in files) {
      expect(traceDiff(_read(f), fresh[_name(f)]), isNull, reason: _name(f));
    }
  });

  test('recording a case twice gives the same text', () {
    final c = traceCases.first;
    expect(encodeTrace(recordTrace(c)), encodeTrace(recordTrace(c)));
  });

  test('the committed traces cover every case the replays need', () {
    final seen = traceCoverage(_committed().map(_read));
    expect(_wanted.difference(seen), isEmpty, reason: 'seen: $seen');
  });

  test('the steered hit traces reach the hazards they are for', () {
    Set<String> marks(String name) {
      final file = File('$traceDirectory/$name.json');
      if (!file.existsSync()) return {};
      return {for (final m in _read(file)['marks']! as List<Object?>) (m! as List<Object?>)[2]! as String};
    }

    expect(marks('car_strong_hits'), containsAll(<String>['shield', 'shieldPop', 'puddle', 'cone']));
    expect(marks('car_off_hits'), containsAll(<String>['puddle', 'cone']));
  });

  test('the drop trace drops a seat while the last call runs', () {
    final file = File('$traceDirectory/last_call_drop.json');
    expect(file.existsSync(), isTrue);
    final t = _read(file);
    final called = (t['marks']! as List<Object?>).cast<List<Object?>>().firstWhere((m) => m[2] == 'lastCallStart');
    final drop = (t['drops']! as List<Object?>).single! as List<Object?>;
    expect(drop[0]! as int, greaterThan(called[0]! as int));
    expect(drop[0]! as int, lessThan(t['steps']! as int));
  });

  test('all traces together are under 6 MB', () {
    final total = _committed().fold<int>(0, (sum, f) => sum + f.lengthSync());
    expect(total, greaterThan(0));
    expect(total, lessThan(_maxTotalBytes));
  });
}

void _recordingTests(Map<String, Map<String, Object?>> fresh) {
  test('every car has one input for every step', () {
    for (final c in traceCases) {
      final t = fresh[c.name]!;
      final inputs = t['inputs'] as Map<String, Object?>?;
      expect(inputs?.length, c.drivers.length, reason: c.name);
      for (final line in inputs!.values) {
        expect(line, matches(RegExp(r'^[L\-R]+$')), reason: c.name);
        expect((line! as String).length, t['steps'], reason: c.name);
      }
    }
  });

  test('the one rng draw places the first rabbit at 1.5 s plus the draw times 12 s', () {
    for (final c in traceCases) {
      final t = fresh[c.name]!;
      final draws = t['rng'] as List<Object?>?;
      expect(draws?.length, 1, reason: c.name);
      // Spec numbers: warning 1.5 s, period 12 s.
      expect(t['rabbitFirstStart'], closeTo(1.5 + (draws!.single! as double) * 12, 1e-12), reason: c.name);
    }
  });

  test('races up to 600 steps keep every state, longer ones every 10th and the last', () {
    for (final c in traceCases) {
      final t = fresh[c.name]!;
      final steps = t['steps'] as int?;
      expect(steps, isNotNull, reason: c.name);
      final stored = [for (final s in t['states']! as List<Object?>) (s! as Map<String, Object?>)['step']];
      final every = steps! <= 600 ? 1 : 10;
      expect(stored, [for (var i = 0; i < steps; i += every) i, steps], reason: c.name);
    }
  });
}

void _diffTests() {
  test('lets a number differ by less than 1e-9', () {
    expect(traceDiff({'x': 1.0}, {'x': 1.0 + 5e-10}), isNull);
  });

  test('reports a number that differs by more than 1e-9', () {
    expect(traceDiff({'x': 1.0}, {'x': 1.0 + 3e-9}), contains(r'$.x'));
  });

  test('compares whole numbers, text and flags exactly', () {
    expect(traceDiff([1], [2]), contains(r'$[0]'));
    expect(traceDiff(['L'], ['R']), contains(r'$[0]'));
    expect(traceDiff([true], [false]), contains(r'$[0]'));
    expect(traceDiff([1], [1.0]), contains(r'$[0]'));
  });

  test('reports a missing key, an extra key and a shorter list', () {
    expect(traceDiff({'a': 1, 'b': 2}, {'a': 1}), contains('keys'));
    expect(traceDiff({'a': 1}, {'a': 1, 'b': 2}), contains('keys'));
    expect(traceDiff([1, 2], [1]), contains('length'));
  });
}
