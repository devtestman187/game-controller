import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/godot/godot_run_record.dart';

const _t = '2026-12-19T10:00:00.000Z';

List<String> _run(String steps) => [for (final s in steps.split('|')) '$_t $s'];

const _cut = 'Log cut here: the earlier lines did not fit.';

void main() {
  group('the line format', () {
    test('a full line parses and writes back the same text', () {
      const text = '$_t firstFrame mem=512 free=300 heat=1 first frame in 120 ms';
      final line = GodotRecordLine.parse(text);
      expect(line, isNotNull);
      expect(line!.step, GodotStep.firstFrame);
      expect(line.memMb, 512);
      expect(line.freeMb, 300);
      expect(line.heat, 1);
      expect(line.note, 'first frame in 120 ms');
      expect(line.toLine(), text);
    });

    test('a line with only the step parses and writes back', () {
      final line = GodotRecordLine.parse('$_t launch');
      expect(line!.step, GodotStep.launch);
      expect(line.memMb, isNull);
      expect(line.note, isNull);
      expect(line.toLine(), '$_t launch');
    });

    test('a note without numbers keeps its words', () {
      final line = GodotRecordLine.parse('$_t shown 120 ms');
      expect(line!.step, GodotStep.shown);
      expect(line.note, '120 ms');
    });

    test('every step name parses to its step', () {
      for (final step in GodotStep.values) {
        expect(GodotRecordLine.parse('$_t ${step.name}')?.step, step, reason: step.name);
      }
    });

    test('half-written, foreign or out-of-range lines give null and never throw', () {
      for (final text in [
        '',
        'hello',
        _t,
        '$_t nosuch',
        '2026-12-19 10:00:00 launch',
        '2026-12-19T10:00:0 launch',
        '$_t launch mem=abc',
        '$_t launch heat=4',
        '$_t launch mem=-1',
        '$_t launch\r',
      ]) {
        expect(GodotRecordLine.parse(text), isNull, reason: text);
      }
    });

    test('a note is at most 200 characters', () {
      expect(GodotRecordLine.parse('$_t launch ${'x' * 200}')?.note?.length, 200);
      expect(GodotRecordLine.parse('$_t launch ${'x' * 201}'), isNull);
    });

    test('the app line carries version, build, os and model', () {
      final line = GodotRecordLine.appLine(time: _t, version: '1.0.17', build: 42, os: 'iOS 26', model: 'iPad');
      expect(line.step, GodotStep.app);
      expect(line.toLine(), '$_t app v=1.0.17 build=42 os=iOS 26 model=iPad');
    });
  });

  group('verdictOf', () {
    test('a run with only the app line is not bad', () {
      final verdict = verdictOf(['$_t app v=1.0.17 build=42 os=iOS 26 model=iPad']);
      expect(verdict.bad, isFalse);
      expect(verdict.lastStep, isNull);
    });

    test('a finished run with no launch is not bad', () {
      expect(verdictOf(_run('finish')).bad, isFalse);
    });

    test('a run that stops in any position step is bad', () {
      for (final step in ['launch', 'view', 'firstFrame', 'connected', 'ready', 'shown']) {
        final verdict = verdictOf(_run('launch|$step'));
        expect(verdict.bad, isTrue, reason: step);
        expect(verdict.lastStep, GodotStep.values.byName(step), reason: step);
        expect(verdict.reason, isNotEmpty);
      }
    });

    test('hidden, finish and background as the last position step are not bad', () {
      for (final last in ['hidden', 'finish', 'background']) {
        final verdict = verdictOf(_run('launch|shown|$last'));
        expect(verdict.bad, isFalse, reason: last);
        expect(verdict.lastStep, GodotStep.values.byName(last), reason: last);
      }
    });

    test('foreground returns to the position before background', () {
      expect(verdictOf(_run('launch|shown|background|foreground')).bad, isTrue);
      final back = verdictOf(_run('launch|hidden|background|foreground'));
      expect(back.bad, isFalse);
      expect(back.lastStep, GodotStep.hidden);
    });

    test('exit or problem after a launch is bad; without a launch it is not', () {
      final exit = verdictOf(_run('launch|exit'));
      expect(exit.bad, isTrue);
      expect(exit.lastStep, GodotStep.exit);
      expect(verdictOf(_run('launch|problem')).bad, isTrue);
      expect(verdictOf(_run('exit')).bad, isFalse);
    });

    test('memory, heat and app lines do not count as the position', () {
      final quiet = verdictOf([
        ..._run('launch|shown|hidden'),
        '$_t memory mem=512 free=300 heat=3',
        '$_t heat heat=2',
      ]);
      expect(quiet.bad, isFalse);
      expect(quiet.lastStep, GodotStep.hidden);
      final loud = verdictOf(_run('launch|shown|memory mem=512 free=300 heat=3'));
      expect(loud.bad, isTrue);
      expect(loud.lastStep, GodotStep.shown);
    });

    test('a half-written last line is ignored', () {
      final verdict = verdictOf([..._run('launch|hidden'), '$_t sh']);
      expect(verdict.bad, isFalse);
      expect(verdict.lastStep, GodotStep.hidden);
    });

    test('steps that arrive while in the background keep the position in the background', () {
      final quiet = verdictOf(_run('launch|background|ready|shown'));
      expect(quiet.bad, isFalse);
      expect(quiet.lastStep, GodotStep.background);
    });

    test('a background run that comes back to the foreground is bad at the last step it reached', () {
      final back = verdictOf(_run('launch|background|ready|shown|foreground'));
      expect(back.bad, isTrue);
      expect(back.lastStep, GodotStep.shown);
    });

    test('hidden while in the background is what foreground returns to', () {
      final back = verdictOf(_run('launch|background|shown|hidden|foreground'));
      expect(back.bad, isFalse);
      expect(back.lastStep, GodotStep.hidden);
    });

    test('a run that exits after a background is bad', () {
      final exit = verdictOf(_run('launch|shown|background|exit'));
      expect(exit.bad, isTrue);
      expect(exit.lastStep, GodotStep.exit);
    });

    test('a finish after a background replaces the position, so foreground does nothing', () {
      final done = verdictOf(_run('launch|shown|background|finish|foreground'));
      expect(done.bad, isFalse);
      expect(done.lastStep, GodotStep.finish);
    });

    test('a second background line changes nothing', () {
      final back = verdictOf(_run('launch|shown|background|background|foreground'));
      expect(back.bad, isTrue);
      expect(back.lastStep, GodotStep.shown);
      final still = verdictOf(_run('launch|shown|background|background'));
      expect(still.bad, isFalse);
      expect(still.lastStep, GodotStep.background);
    });

    test('foreground outside the background does nothing', () {
      final front = verdictOf(_run('launch|shown|foreground'));
      expect(front.bad, isTrue);
      expect(front.lastStep, GodotStep.shown);
    });

    test('a death at prepare is bad, at prepare', () {
      final verdict = verdictOf(_run('prepare'));
      expect(verdict.bad, isTrue);
      expect(verdict.lastStep, GodotStep.prepare);
    });

    test('several prepare lines in a row keep the position at prepare', () {
      final verdict = verdictOf(_run('prepare|prepare'));
      expect(verdict.bad, isTrue);
      expect(verdict.lastStep, GodotStep.prepare);
    });

    test('prepare with the app backgrounded last is not bad', () {
      final verdict = verdictOf(_run('prepare|background'));
      expect(verdict.bad, isFalse);
      expect(verdict.lastStep, GodotStep.background);
    });

    test('prepare then prepared is not bad', () {
      final verdict = verdictOf(_run('prepare|prepared'));
      expect(verdict.bad, isFalse);
      expect(verdict.lastStep, GodotStep.prepared);
    });

    test('prepare, prepared, then a launch that dies on the next night is bad at launch', () {
      final verdict = verdictOf(_run('prepare|prepared|launch'));
      expect(verdict.bad, isTrue);
      expect(verdict.lastStep, GodotStep.launch);
    });

    test('prepare, problem, finish is not bad', () {
      final verdict = verdictOf(_run('prepare|problem|finish'));
      expect(verdict.bad, isFalse);
      expect(verdict.lastStep, GodotStep.finish);
    });
  });

  group('the version block', () {
    const block = GodotBlock(version: '1.0.17', reason: 'crash on launch', at: _t);

    test('a block writes its JSON and reads it back', () {
      expect(block.toJson(), '{"version":"1.0.17","reason":"crash on launch","at":"2026-12-19T10:00:00.000Z"}');
      final back = GodotBlock.fromJson(block.toJson());
      expect(back?.version, '1.0.17');
      expect(back?.reason, 'crash on launch');
      expect(back?.at, _t);
    });

    test('unreadable JSON or a missing field is no block', () {
      expect(GodotBlock.fromJson('not json'), isNull);
      expect(GodotBlock.fromJson('[1]'), isNull);
      expect(GodotBlock.fromJson('{"version":"1.0.17"}'), isNull);
    });

    test('only the blocked version is refused', () {
      expect(godotAllowed(version: '1.0.17', block: block), isFalse);
      expect(godotAllowed(version: '1.0.18', block: block), isTrue);
      expect(godotAllowed(version: '1.0.17'), isTrue);
      expect(godotAllowed(version: '1.0.17', block: GodotBlock.fromJson('garbage')), isTrue);
    });
  });

  group('filterReport', () {
    test('player names are replaced whole words, any case', () {
      expect(
        filterReport('Ada scored 28.8 ms on 1.0.17, ada again', names: ['Ada']),
        '<name> scored 28.8 ms on 1.0.17, <name> again',
      );
    });

    test('a one-letter name is replaced too', () {
      expect(filterReport('A ran a race', names: ['A']), '<name> ran <name> race');
    });

    test('the longest name goes first', () {
      expect(filterReport('Ada Lee and Ada', names: ['Ada', 'Ada Lee']), '<name> and <name>');
    });

    test('ids are replaced by <id>', () {
      expect(filterReport('id p0 ok', ids: ['p0']), 'id <id> ok');
    });

    test('the player id in an engine warning goes even when no id is known', () {
      const line = "map home: player 'p7' has no number seat; its pawn is skipped";
      const filtered = "map home: player '<id>' has no number seat; its pawn is skipped";
      expect(filterReport(line), filtered);
      expect(filterReport(filtered), filtered);
    });

    test('keys, addresses, URLs and UUIDs are replaced', () {
      expect(filterReport('0123456789abcdef0123456789abcdef'), '<key>');
      expect(filterReport('192.168.1.20'), '<address>');
      expect(filterReport('2001:db8:0:0:0:0:0:1'), '<address>');
      expect(filterReport('fe80::1'), '<address>');
      expect(filterReport('ws://10.0.0.2:8080/feed'), '<address>');
      expect(filterReport('https://host.example/room'), '<address>');
      expect(filterReport('123e4567-e89b-12d3-a456-426614174000'), '<id>');
    });

    test('the part of a path after the user folder is replaced', () {
      expect(filterReport('/Users/ada/Library/x.log'), '/Users/<path>');
      expect(filterReport('C:\\Users\\ada\\AppData'), 'C:\\Users\\<path>');
      expect(filterReport('/home/ada/x'), '/home/<path>');
      expect(filterReport('/Containers/Data/y'), '/Containers/<path>');
    });

    test('times, decimals and versions with v= stay', () {
      const text = '28.8 ms at 10:00:05.000 v=1.2.3.4 and 1.0.17';
      expect(filterReport(text), text);
    });

    test('placeholders are not filtered again', () {
      const placeholders = '<name> <id> <key> <address> <path>';
      expect(filterReport(placeholders, names: ['name', 'key', 'address', 'path'], ids: ['id']), placeholders);
    });

    test('every private kind is gone after one pass, and a second pass changes nothing', () {
      const raw =
          'Ada (p0) joined 192.168.1.20 via ws://10.0.0.2:8080/feed key 0123456789abcdef0123456789abcdef '
          'id 123e4567-e89b-12d3-a456-426614174000 at /Users/ada/x fe80::1 took 28.8 ms v=1.0.17';
      const once =
          '<name> (<id>) joined <address> via <address> key <key> '
          'id <id> at /Users/<path> <address> took 28.8 ms v=1.0.17';
      final filtered = filterReport(raw, names: ['Ada'], ids: ['p0']);
      expect(filtered, once);
      expect(filterReport(filtered, names: ['Ada'], ids: ['p0']), once);
    });
  });

  group('buildProblemReport', () {
    const record = ['REC'];

    test('with no engine log the record alone comes back', () {
      expect(buildProblemReport(record: record, maxChars: 100), 'REC');
    });

    test('a log that fits comes whole after the record', () {
      expect(buildProblemReport(record: record, engineLog: 'one\ntwo', maxChars: 100), 'REC\none\ntwo');
    });

    // 65 characters in six 10-character lines: the whole log with the record is 69.
    const log = 'aaaaaaaaaa\nbbbbbbbbbb\ncccccccccc\ndddddddddd\neeeeeeeeee\nffffffffff';

    test('a long log keeps its end, cut at a line start, with one cut line', () {
      // 3 (record) + 1 + 44 (cut line) + 1 + 10 = 59: the room fits the last line and nothing more.
      expect(buildProblemReport(record: record, engineLog: log, maxChars: 60), 'REC\n$_cut\nffffffffff');
      // Room for 9 characters of tail: no whole line fits, so only the cut line is left.
      expect(buildProblemReport(record: record, engineLog: log, maxChars: 58), 'REC\n$_cut');
    });

    test('a log that fits in full is not cut', () {
      expect(buildProblemReport(record: record, engineLog: log, maxChars: 69), 'REC\n$log');
    });

    test('when only the cut line fits, it comes alone', () {
      expect(buildProblemReport(record: record, engineLog: log, maxChars: 3 + 1 + 44), 'REC\n$_cut');
      expect(buildProblemReport(record: record, engineLog: log, maxChars: 3 + 1 + 43), 'REC');
    });

    test('the record is never cut', () {
      expect(buildProblemReport(record: record, engineLog: 'one', maxChars: 2), 'REC');
    });
  });
}
