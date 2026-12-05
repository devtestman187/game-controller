// Checks for the tune6 night-simulator command line in run_sim_tune6.dart: the option parsing, the cell list against
// tune5's, a tiny run against run_sim_v5's code, the CSV and the tables. A plain Dart script: run with
// `dart run tools/sim/run_sim_tune6_test.dart`. Prints PASS or FAIL per check and sets the exit code to 1 when any
// check fails.
import 'dart:io';

import 'run_sim_tune6.dart';
import 'run_sim_v5.dart';
import 'v5_stats.dart';
import 'variants.dart';

/// Nights per cell in the checks that run the command: small, so the checks stay quick.
const testNights = 2;

/// Seed of the first night in these checks.
const testSeed = 3;

/// Nights of the one-cell comparison with run_sim_v5's code.
const tinyNights = 20;

void check(String name, bool ok) {
  if (ok) {
    print('PASS $name');
  } else {
    print('FAIL $name');
    exitCode = 1;
  }
}

void main() {
  _checkParse();
  _checkCells();
  _checkTinyRun();
  final dir = Directory.systemTemp.createTempSync('run_sim_tune6_test');
  try {
    _checkFiles(dir);
    _checkGuard(dir);
  } finally {
    dir.deleteSync(recursive: true);
  }
}

/// The variant names joined by commas.
String names(List<StudyVariant>? variants) =>
    variants?.map((v) => v.name).join(',') ?? 'null';

/// Whether [args] are refused (null run).
bool refused(List<String> args) => parseTune6Args(args) == null;

/// (a) Parsing: the defaults, the player range, the variant list and the refusals.
void _checkParse() {
  final defaults = parseTune6Args([]);
  check(
    'no options give the defaults: V0, V6, V7 at 5-8 players, 5000 nights, seed 17, team chance 0.2',
    defaults != null &&
        names(defaults.variants) == 'v0,v6,v7' &&
        defaults.players.join(',') == '5,6,7,8' &&
        defaults.nights == defaultNights &&
        defaults.seed == defaultSeed &&
        defaults.teamChance == defaultTeamChance &&
        defaults.outPath == defaultTune6OutPath &&
        defaults.tablesPath == defaultTune6TablesPath,
  );
  check(
    '--players 5-8 gives 5, 6, 7, 8',
    parseTune6Args(['--players', '5-8'])?.players.join(',') == '5,6,7,8',
  );
  check(
    '--players 6 gives 6 alone',
    parseTune6Args(['--players', '6'])?.players.join(',') == '6',
  );
  check(
    '--players 6-7 gives 6, 7',
    parseTune6Args(['--players', '6-7'])?.players.join(',') == '6,7',
  );
  check(
    '--variants v0,v6 gives V0 and V6',
    names(parseTune6Args(['--variants', 'v0,v6'])?.variants) == 'v0,v6',
  );
  check(
    '--variants v7,v0 keeps the canonical order v0, v7',
    names(parseTune6Args(['--variants', 'v7,v0'])?.variants) == 'v0,v7',
  );
  check('--nights, --seed, --team-chance, --out and --tables are read', () {
    final run = parseTune6Args([
      '--nights', '7', '--seed', '9', '--team-chance', '0.4',
      '--out', 'a.csv', '--tables', 'b.md', //
    ]);
    return run != null &&
        run.nights == 7 &&
        run.seed == 9 &&
        run.teamChance == 0.4 &&
        run.outPath == 'a.csv' &&
        run.tablesPath == 'b.md';
  }());
  check('an unknown variant is refused', refused(['--variants', 'v1']));
  check('a repeated variant is refused', refused(['--variants', 'v0,v0']));
  check('an empty variant list is refused', refused(['--variants', '']));
  check(
    '2-4 players are refused (the study plays 5-8 only)',
    refused(['--players', '2-4']) &&
        refused(['--players', '4']) &&
        refused(['--players', '4-6']),
  );
  check('9 players are refused', refused(['--players', '5-9']));
  check(
    'a backward or malformed range is refused',
    refused(['--players', '8-5']) &&
        refused(['--players', 'x']) &&
        refused(['--players', '5-']),
  );
  check('an unknown option is refused', refused(['--bogus', '1']));
  check('an odd argument count is refused', refused(['--nights']));
  check('a team chance above 1 is refused', refused(['--team-chance', '1.5']));
  check('a nights count below 1 is refused', refused(['--nights', '0']));
  check(
    'the usage line names the command and its options',
    tune6Usage ==
        'usage: dart run tools/sim/run_sim_tune6.dart [--variants v0,v6,v7] [--players 5-8] [--nights N] [--seed S] '
            '[--team-chance P] [--out <csv>] [--tables <md>]',
  );
}

/// (b) The cell list: 180 cells in variant order, V6 and V7 never below 5 players, V0 equal to run_sim_v5's V0 cells.
void _checkCells() {
  final run = parseTune6Args([
    '--nights',
    '$testNights',
    '--seed',
    '$testSeed',
    '--team-chance',
    '0.35',
  ])!;
  final cells = tune6Cells(run);
  final ids = cells.map(v5RowId).toList();
  check('the default grid has 180 cells', cells.length == 180);
  check('there are no duplicate row ids', ids.toSet().length == ids.length);
  check(
    'the blocks run V0, V6, V7 at 60 cells each',
    ids.first == 'V0-p5-adult-allBuild' &&
        ids[60] == 'V6-p5-adult-allBuild' &&
        ids[120] == 'V7-p5-adult-allBuild' &&
        ids.last == 'V7-p8-kids-seat3',
  );
  check(
    'V6 and V7 never play below 5 players',
    cells
        .where((c) => c.variant != StudyVariant.v0)
        .every((c) => c.players >= 5),
  );
  final v5V0 = v5Cells(
    testNights,
    testSeed,
    0.35,
  ).where((c) => c.variant == StudyVariant.v0 && c.players >= 5).toList();
  final v0 = cells.where((c) => c.variant == StudyVariant.v0).toList();
  bool same(V5Cell a, V5Cell b) =>
      v5RowId(a) == v5RowId(b) &&
      a.nights == b.nights &&
      a.seed == b.seed &&
      a.teamChance == b.teamChance;
  check(
    'the V0 cells equal run_sim_v5\'s V0 cells for 5-8 players (id, nights, seed, team chance, order)',
    v0.length == v5V0.length &&
        [for (var i = 0; i < v0.length; i++) same(v0[i], v5V0[i])]
            .every((b) => b),
  );
  final narrow = tune6Cells(
    parseTune6Args(['--variants', 'v6', '--players', '7'])!,
  );
  check(
    '--variants v6 --players 7 gives the 15 cells of V6 at 7 players',
    narrow.length == 15 &&
        narrow.every((c) => c.variant == StudyVariant.v6 && c.players == 7),
  );
}

/// (c) A tiny run of one V0 cell gives the existing columns that run_sim_v5's code gives, and two new columns.
void _checkTinyRun() {
  final cell = V5Cell(
    variant: StudyVariant.v0,
    players: 5,
    population: 'adult',
    mix: 'allMixed',
    nights: tinyNights,
    seed: defaultSeed,
    teamChance: defaultTeamChance,
  );
  final row = runTune6Cell(cell);
  final old = v5CsvRow(runV5Cell(cell));
  final line = tune6CsvRow(row);
  check(
    'the tiny run gives the same existing columns as run_sim_v5 for the same V0 cell',
    line.startsWith('$old,'),
  );
  final extra = line.substring(old.length + 1).split(',');
  check(
    'two new columns follow, in four decimals',
    extra.length == 2 &&
        extra.every((v) => RegExp(r'^\d+\.\d{4}$').hasMatch(v)) &&
        double.parse(extra[1]) <= 1,
  );
  check(
    'the header is v5CsvHeader plus bottom_half_end_distance and comeback_rate',
    tune6CsvHeader == '$v5CsvHeader,bottom_half_end_distance,comeback_rate',
  );
  check(
    'the new columns are as many as the header adds',
    tune6CsvHeader.split(',').length == line.split(',').length,
  );
}

/// (d) A run writes the CSV and the tables and is byte-identical on a second run.
void _checkFiles(Directory dir) {
  Tune6Run runTo(String name) => parseTune6Args([
    '--variants',
    'v0,v6,v7',
    '--players',
    '5',
    '--nights',
    '$testNights',
    '--out',
    '${dir.path}/$name.csv',
    '--tables',
    '${dir.path}/$name.md',
  ])!;
  final first = runTo('first');
  final rows = runSimTune6(first);
  check(
    'runSimTune6 returns one row per cell',
    rows != null && rows.length == 45,
  );
  final lines = File(first.outPath).readAsLinesSync();
  check(
    'the CSV has the header and 45 rows',
    lines.length == 46 && lines.first == tune6CsvHeader,
  );
  runSimTune6(runTo('second'));
  check(
    'a second run writes a byte-identical CSV and tables',
    File('${dir.path}/second.csv').readAsStringSync() ==
            File(first.outPath).readAsStringSync() &&
        File('${dir.path}/second.md').readAsStringSync() ==
            File(first.tablesPath).readAsStringSync(),
  );
  final text = File(first.tablesPath).readAsStringSync();
  final headings = text.split('\n').where((l) => l.startsWith('## ')).toList();
  check(
    'the tables have the ranges section and the V6 and V7 difference sections',
    headings.join('|') == '## Ranges over the mixes|## Paired differences V6 - V0|## Paired differences V7 - V0',
  );
  check(
    'the ranges use the lo[X]-hi[Y] form for V0, V6 and V7',
    text.contains('- V0 adult p5: cpr ') &&
        text.contains('- V7 kids p5: cpr ') &&
        RegExp(r'cpr \d\.\d{4}\[\w+\]-\d\.\d{4}\[\w+\]').hasMatch(text),
  );
  final diffRows = text
      .split('\n')
      .where((l) => l.startsWith('| V6-p5-') || l.startsWith('| V7-p5-'))
      .length;
  check('each paired section has 15 cell rows', diffRows == 30);
  final only = parseTune6Args([
    '--variants',
    'v6',
    '--players',
    '5',
    '--nights',
    '$testNights',
    '--out',
    '${dir.path}/v6.csv',
    '--tables',
    '${dir.path}/v6.md',
  ])!;
  runSimTune6(only);
  check(
    'with no V0 run there are no paired sections',
    !File(only.tablesPath).readAsStringSync().contains('Paired differences'),
  );
}

/// (e) The guard: a rule file digest that changes during the run gives null and writes nothing.
void _checkGuard(Directory dir) {
  var calls = 0;
  String changing(List<String> paths) {
    calls += 1;
    return calls == 1 ? 'before' : 'after';
  }

  final run = parseTune6Args([
    '--variants',
    'v0',
    '--players',
    '5',
    '--nights',
    '1',
    '--out',
    '${dir.path}/guard.csv',
    '--tables',
    '${dir.path}/guard.md',
  ])!;
  check(
    'a rule file that changes during the run gives null and writes nothing',
    runSimTune6(run, digest: changing) == null &&
        !File(run.outPath).existsSync() &&
        !File(run.tablesPath).existsSync(),
  );
}
