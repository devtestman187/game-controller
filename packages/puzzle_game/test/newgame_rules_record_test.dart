/// Records what today's puzzle checker says, so the GDScript port in `newgame/`
/// can be proved equal to it. The committed fixture must equal what today's
/// code builds; `--dart-define=RECORD=true` rewrites it instead.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/game_kit.dart';
import 'package:puzzle_game/puzzle_game.dart';

import 'support/library_files.dart';

const _record = bool.fromEnvironment('RECORD');
const _fixture = '../../newgame/tests/fixtures/rules_today.json';

/// The starts the checker tries, and the ones whose tray places are recorded.
const _startSeeds = 200;
const _placeSeeds = [0, 1, 13, 199];

/// The phone match's starts the size rule lays out: 1 to 21.
const _phoneSeeds = 21;

String _piece(String id, String shape, {String color = '"red"', String at = '[20, 20]', String extra = ''}) =>
    '{"id": "$id", "shape": $shape, "color": $color, "at": $at$extra}';

String _rect(String id, num width, num height, num x, num y, {String extra = '', String color = '"red"'}) =>
    _piece(id, '{"rect": [$width, $height]}', at: '[$x, $y]', extra: extra, color: color);

const _turn = ', "rotated": true';
const _big = ', "big": true';

/// [count] pieces in a row, each [width] x 8.
List<String> _row(int count, {num width = 8, String extra = ''}) => [
  for (var i = 0; i < count; i++)
    _rect(
      'p$i',
      width,
      8,
      8 + i * (width + 2),
      20,
      extra: extra,
      // A longer row takes smaller color steps, to stay inside six hex digits.
      color: '"#${(0x903020 + i * (count > 6 ? 0x070707 : 0x101010)).toRadixString(16)}"',
    ),
];

/// [count] pieces of different sizes, so no two share a shape.
List<String> _sizes(int count, {String extra = ''}) => [
  for (var i = 0; i < count; i++)
    _rect(
      'p$i',
      6 + i * 0.5,
      5 + i * 0.4,
      8 + i * 5.5,
      20,
      extra: extra,
      color: '"#${(0x903020 + i * 0x080808).toRadixString(16).padLeft(6, '0')}"',
    ),
];

String _puzzle(List<String> pieces, {String level = 'easy', String id = 'x'}) =>
    '{"id": "$id", "name": "$id", "level": "$level", "pieces": [${pieces.join(', ')}]}';

/// The broken puzzles, by case name, each as its file's text.
Map<String, String> _broken() => {
  'piece id twice': _puzzle([_rect('a', 4, 4, 20, 20), _rect('a', 4, 5, 40, 20, color: '"green"')]),
  'twin one': _puzzle(_row(4)),
  'twin two': _puzzle(_row(5)),
  'kind': _puzzle([
    _rect('a', 4, 4, 20, 20, extra: ', "kind": "wave"'),
    _rect('b', 6, 4, 40, 20, extra: ', "kind": "wave"'),
  ]),
  'held': _puzzle([_piece('arrow', '{"polygon": [[0, 0], [10, 0], [5, 8]]}')]),
  'board sunny': _puzzle([_piece('ghost', '{"rect": [4, 4]}', color: '"#FFEFD0"')]),
  'board night': _puzzle([_piece('dusk', '{"rect": [4, 4]}', color: '"#30297A"')]),
  'pair': _puzzle([_rect('a', 4, 4, 20, 20), _rect('b', 6, 4, 40, 20)]),
  'easy too few': _puzzle(_row(3)),
  'easy too many': _puzzle(_row(6)),
  'easy turned': _puzzle(_row(4, extra: _turn)),
  'easy repeated': _puzzle([_rect('a', 8, 8, 10, 20), ..._row(3)]),
  'medium too few': _puzzle(_sizes(7), level: 'medium'),
  'medium too many': _puzzle(_sizes(11), level: 'medium'),
  'medium big': _puzzle(_sizes(9, extra: _big), level: 'medium'),
  'medium repeated': _puzzle([
    _rect('a', 8, 8, 10, 20),
    _rect('b', 8, 8, 30, 20),
    _rect('c', 8, 8, 50, 20),
    ..._row(5, width: 10),
  ], level: 'medium'),
  'hard too few': _puzzle(_sizes(9), level: 'hard'),
  'hard too many': _puzzle(_sizes(13, extra: _turn), level: 'hard'),
  'hard repeated': _puzzle(_row(10, width: 5, extra: _turn), level: 'hard'),
  'turned one': _puzzle([
    _rect('a', 8, 4, 10, 20, extra: _turn),
    _rect('b', 6, 4, 25, 20),
    _rect('c', 4, 7, 40, 20),
    _rect('d', 5, 3, 55, 20),
  ]),
  'turned circle': _puzzle([
    _rect('a', 8, 4, 10, 20, extra: _turn),
    _piece('b', '{"circle": 5}', at: '[30, 20]', extra: _turn),
  ], level: 'medium'),
  'past left': _puzzle([_rect('a', 10, 10, 2, 36)]),
  'past up': _puzzle([_rect('a', 10, 10, 40, 2)]),
  'past right': _puzzle([_rect('a', 10, 10, 78, 36)]),
  'past down': _puzzle([_rect('a', 10, 10, 40, 70)]),
  'past corner': _puzzle([_rect('a', 10, 10, 78, 70)]),
  'crowded': _puzzle([for (var i = 0; i < 5; i++) _piece('c$i', '{"rect": [60, 50]}', at: '[40, 36]')]),
  'rods': _puzzle([
    _piece('a', '{"rect": [6, 40]}', color: '"#D03030"', at: '[20, 30]', extra: _turn),
    _piece('b', '{"rect": [6, 36]}', color: '"#3050D0"', at: '[32, 28]', extra: _turn),
    _piece('c', '{"rect": [40, 6]}', color: '"#30A040"', at: '[38, 60]', extra: _turn),
    _piece('d', '{"circle": 8}', color: '"#E08020"', at: '[52, 30]'),
    _piece('e', '{"rect": [12, 10]}', color: '"#8040C0"', at: '[58, 42]', extra: _big),
    _piece('f', '{"rect": [10, 12]}', color: '"#20A0A0"', at: '[14, 50]'),
  ], level: 'medium'),
  'span': _puzzle([
    _rect('a', 8, 8, 12, 12),
    _rect('b', 8, 8, 22, 12),
    _rect('c', 8, 8, 12, 22),
    _rect('d', 8, 8, 22, 22),
  ]),
  'size': _puzzle([_rect('big', 30, 20, 30, 30), _piece('dot', '{"circle": 1.5}', at: '[60, 30]')]),
};

/// Words from every rule and message variant in the rule book: each must be in
/// some recorded issue of that rule.
const _variants = {
  'id': ['two pieces have this id', '2 puzzles have this id'],
  'kind': ['must have the same shape'],
  'held': ['is on or outside its shape'],
  'board': ['from the Sunny board; it needs 0.15', 'from the Night board; it needs 0.15'],
  'pair': ['two pieces need 0.08 apart'],
  'level': [
    'an Easy puzzle has 4 to 5 pieces',
    'at most 2 pieces turned',
    'an Easy puzzle has at most 0 such pairs',
    'a Medium puzzle has 8 to 10 pieces',
    'a Medium puzzle has 1 or 2 big pieces',
    'a Medium puzzle starts at least 4 pieces turned',
    'a Medium puzzle has at most 1 such pair.',
    'a Hard puzzle has 10 to 12 pieces',
    'a Hard puzzle has 3 or 4 big pieces',
    'it does not start turned',
    'a Hard puzzle starts at least 6 pieces turned',
    'a Hard puzzle has at most 2 such pairs',
  ],
  'turned': ['every puzzle starts at least 2 pieces turned'],
  'fit': [
    'left past the board',
    'up past the board',
    'right past the board',
    'down past the board',
    'right, ',
    'too big for the tray on one board',
    'the split screen draws it at',
    'tray box overlaps',
    'tray box leaves the tray',
  ],
  'span': ['needs 60% of one side'],
  'size': ['mm across on the narrowest phone'],
  'listing': ['is missing. Add the file', 'is not listed in index.json'],
};

List<List<String?>> _issues(List<LevelIssue> issues) => [
  for (final issue in issues) [(issue.rule as PuzzleRule).name, issue.part, issue.message],
];

/// The lowest px per unit on the narrowest phone, over the size rule's starts
/// and both sides.
double _lowestPxPerUnit(Puzzle puzzle) => [
  for (var seed = 1; seed <= _phoneSeeds; seed++)
    for (final side in PuzzleSide.values)
      PuzzleCamera.scale(
        SplitLayout.of(puzzle, seed, target: LayoutTarget.phones),
        PuzzleCamera.side(side),
        narrowestPhoneSafeArea,
      ),
].reduce(min);

/// What one puzzle's case holds, after its name.
Map<String, Object?> _look(Puzzle puzzle, List<Puzzle> library) {
  final starts = <List<double>>[];
  final places = <String, List<List<double>>>{};
  for (var seed = 0; seed < _startSeeds; seed++) {
    final game = PuzzleGame(puzzle, random: Random(seed));
    starts.add([for (final piece in game.pieces) piece.angle]);
    if (_placeSeeds.contains(seed)) {
      places['$seed'] = [
        for (final piece in game.pieces) [piece.pos.dx, piece.pos.dy],
      ];
    }
  }
  return {
    'issues': _issues(checkPuzzle(puzzle, library: library)),
    'pxPerUnit': _lowestPxPerUnit(puzzle),
    'splitScale': SplitLayout.of(puzzle, 0).scale,
    'starts': starts,
    'places': places,
  };
}

Map<String, Object?> _libraryCase(
  String name,
  List<String> cases,
  List<Puzzle> puzzles,
  List<String> index,
  List<String> files,
) => {
  'name': name,
  'cases': cases,
  'index': index,
  'files': files,
  'issues': _issues(checkLibrary(puzzles, index: index, files: files)),
};

Map<String, Object?> _constants() => {
  'minPieceMm': minPieceMm,
  'phonePxPerMm': phonePxPerMm,
  'narrowestPhoneSafeArea': [narrowestPhoneSafeArea.width, narrowestPhoneSafeArea.height],
  'pieceBoardDistance': pieceBoardDistance,
  'piecePairDistance': piecePairDistance,
  'boards': {for (final MapEntry(:key, :value) in PiecePalette.boards.entries) key: hexOf(value)},
  // In the order the alternatives are picked from: the two nearest of these.
  'colors': [
    for (final token in PiecePalette.all) [token.name, token.hex],
  ],
};

typedef _Fixture = ({List<Map<String, Object?>> cases, List<Map<String, Object?>> libraries});

_Fixture _build() {
  final ids = indexIds();
  final library = puzzleLibrary();
  final broken = _broken();
  final parsed = {for (final MapEntry(:key, :value) in broken.entries) key: Puzzle.parse(value)};
  final files = puzzleFiles()..sort();
  return (
    cases: [
      for (final (i, id) in ids.indexed) {'id': id, ..._look(library[i], library)},
      for (final MapEntry(:key, :value) in broken.entries) {'name': key, 'json': value, ..._look(parsed[key]!, [])},
    ],
    libraries: [
      _libraryCase('today', ids, library, ids, files),
      _libraryCase('twin ids', ['twin one', 'twin two'], [parsed['twin one']!, parsed['twin two']!], ['x'], ['x']),
      _libraryCase('listing', ['twin one'], [parsed['twin one']!], ['x', 'missing'], ['x', 'extra']),
    ],
  );
}

/// Compact JSON with one case to a line, so a change shows where it is.
String _encode(_Fixture fixture) {
  String lines(List<Object?> items) => items.map(jsonEncode).join(',\n');
  return '{"constants":${jsonEncode(_constants())},\n"cases":[\n${lines(fixture.cases)}\n],\n'
      '"libraries":[\n${lines(fixture.libraries)}\n]}\n';
}

/// Fails at the first line and column where [got] differs from [want], with a
/// little of each, rather than printing the whole file.
void _expectSame(String got, String want) {
  if (got == want) return;
  final gotLines = got.split('\n');
  final wantLines = want.split('\n');
  for (var line = 0; line < max(gotLines.length, wantLines.length); line++) {
    final a = line < gotLines.length ? gotLines[line] : '';
    final b = line < wantLines.length ? wantLines[line] : '';
    if (a == b) continue;
    var column = 0;
    while (column < min(a.length, b.length) && a[column] == b[column]) {
      column++;
    }
    String near(String text) => text.substring(max(0, column - 60), min(text.length, column + 60));
    fail(
      'The committed fixture differs from today\'s checker at line ${line + 1}, column ${column + 1}.\n'
      'committed: ${near(a)}\ntoday:     ${near(b)}',
    );
  }
}

void main() {
  late final _Fixture today = _build();

  test('every rule and message variant has a recorded case', () {
    final recorded = [
      for (final entry in [...today.cases, ...today.libraries]) ...entry['issues']! as List<List<String?>>,
    ];
    final missing = [
      for (final MapEntry(key: rule, value: words) in _variants.entries)
        for (final word in words)
          if (!recorded.any((issue) => issue[0] == rule && issue[2]!.contains(word))) '$rule: $word',
    ];
    expect(missing, isEmpty);
    expect(_variants.keys.toSet(), {for (final rule in PuzzleRule.values) rule.name});
  });

  test('the committed fixture is what today\'s checker says', () {
    final file = File(_fixture);
    final want = _encode(today);
    if (_record) file.writeAsStringSync(want);
    // A Windows checkout may give the file CRLF line ends.
    _expectSame(file.readAsStringSync().replaceAll('\r\n', '\n'), want);
    expect(file.lengthSync(), lessThan(1500000));
  });
}
