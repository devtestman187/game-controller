import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'city_light_record_support.dart';

/// The light record of the City life layer (lighting standard, L1 slice 1): the draw calls, paints and glow hashes
/// of day and night frames. Each record is compared with a fixture in fixtures/. A missing fixture is written from
/// the code's record and the test fails once with "fixture written"; check the file, then rerun.
///
/// Later slices move the lamp, sway and glow code onto the shared kit; this record must not change.

const _fixtureDir = 'test/city/art/fixtures';

/// Compares [lines] with the fixture [name], writing it first when it is missing.
void expectFixture(String name, List<String> lines) {
  final path = '$_fixtureDir/city_light_record_$name.txt';
  final text = '${lines.join('\n')}\n';
  final file = File(path);
  if (!file.existsSync()) {
    file.createSync(recursive: true);
    file.writeAsStringSync(text);
    fail('fixture written: $path (check it, then rerun)');
  }
  expect(firstDifferentLine(text, file.readAsStringSync()), isNull, reason: 'record $name differs from $path');
}

void main() {
  test('day at t = 0 matches its fixture', () {
    expectFixture('day_t0', stepLines('day', day: true, seconds: 0));
  });

  test('day at t = 2.5 s matches its fixture', () {
    expectFixture('day_t2_5', stepLines('day', day: true, seconds: 2.5));
  });

  test('night at t = 0 matches its fixture', () {
    expectFixture('night_t0', stepLines('night', day: false, seconds: 0));
  });

  test('night at t = 2.5 s matches its fixture', () {
    expectFixture('night_t2_5', stepLines('night', day: false, seconds: 2.5));
  });

  test('Mix day, night, day: the last day frame equals the first, and night does not paint like day', () {
    final first = stepLines('day', day: true, seconds: 0);
    final night = stepLines('night', day: false, seconds: 0);
    final last = stepLines('day', day: true, seconds: 0);
    expect(night, isNot(equals(first)), reason: 'night must differ from day');
    expect(last, equals(first), reason: 'a day after a night must show the day frame again, never a stale one');
    expectFixture('mix_day_night_day', [...first, ...night, ...last, ...stepLines('night', day: false, seconds: 2.5)]);
  });

  group('firstDifferentLine', () {
    test('LF and CRLF text with the same lines is not a difference', () {
      expect(firstDifferentLine('a\nb\n', 'a\r\nb\r\n'), isNull);
    });

    test('a real difference is still reported on its line', () {
      expect(firstDifferentLine('a\nb\n', 'a\r\nc\r\n'), isNotNull);
    });
  });
}
