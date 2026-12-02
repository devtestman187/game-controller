// Checks for the tune5 night-simulator command line in run_sim_v5.dart. A plain Dart script: run with
// `dart run tools/sim/run_sim_v5_test.dart` (tools/tests/sim-test.sh runs it). Prints PASS or FAIL per check and sets
// the exit code to 1 when any fails. The timing check prints one GRID5 line; it asserts no time.
import 'dart:io';

import 'run_sim_v3.dart' show rulesDigest;
import 'run_sim_v5.dart';
import 'sim_cell.dart';
import 'sim_report.dart';
import 'strategies.dart';
import 'v5_stats.dart';
import 'variants.dart';

/// Nights per cell in the checks that run the command: small, so the checks stay quick.
const testNights = 2;

/// Seed of the first night in these checks.
const testSeed = 3;

/// Nights per cell in the timing check. The default nights are set from its GRID5 line (see defaultNights).
const timingNights = 5;

/// The number of cells in the full grid: V0, V1, V2 and B at 2-8 players, V4 and V5 at 5-8 players, times 3
/// populations and 5 seat mixes.
const gridCellCount = 540;

/// The cells of the V0, V1, V2 and B blocks: 7 player counts times 3 populations times 5 mixes.
const blockCellCount = 105;

/// The cells of the V4 and V5 blocks: 4 player counts times 3 populations times 5 mixes.
const largeNightBlockCellCount = 60;

/// The headings of the tables file, in order: the three headline sections, then one section per variant.
const expectedHeadings = [
  '## V0 vs B',
  '## V0 vs V3',
  '## 5-8 players: V0, V4, V5',
  '## Every cell: V0',
  '## Every cell: V1',
  '## Every cell: V2',
  '## Every cell: B',
  '## Every cell: V4',
  '## Every cell: V5',
];

void check(String name, bool ok) {
  if (ok) {
    print('PASS $name');
  } else {
    print('FAIL $name');
    exitCode = 1;
  }
}

void main() {
  final dir = Directory.systemTemp.createTempSync('run_sim_v5_test');
  try {
    final run = V5Run(
      nights: testNights,
      seed: testSeed,
      teamChance: defaultTeamChance,
      outPath: '${dir.path}/first.csv',
      tablesPath: '${dir.path}/first.md',
    );
    _checkGrid();
    _checkRun(run, '${dir.path}/second.csv', '${dir.path}/second.md');
    _checkParse();
    _checkTables(run);
    _checkGuard(dir);
    _checkTiming();
  } finally {
    dir.deleteSync(recursive: true);
  }
}

/// (a) The grid: 540 cells, in variant, players, population, mix order, with no duplicate row id.
void _checkGrid() {
  final cells = v5Cells(testNights, testSeed, defaultTeamChance);
  final ids = cells.map(v5RowId).toList();
  check('v5Cells gives 540 cells', cells.length == gridCellCount);
  check('v5Cells gives no duplicate row ids', ids.toSet().length == ids.length);
  check(
    'v5Cells starts at V0-p2-adult-allBuild',
    ids.first == 'V0-p2-adult-allBuild',
  );
  check('v5Cells ends at V5-p8-kids-seat3', ids.last == 'V5-p8-kids-seat3');
  check(
    'the V1, V2 and B blocks follow V0 and each has 105 cells',
    ids[blockCellCount] == 'V1-p2-adult-allBuild' &&
        ids[2 * blockCellCount] == 'V2-p2-adult-allBuild' &&
        ids[3 * blockCellCount] == 'B-p2-adult-allBuild',
  );
  check(
    'the V4 block starts at 5 players, after the four 105-cell blocks',
    ids[4 * blockCellCount] == 'V4-p5-adult-allBuild',
  );
  check(
    'the V5 block starts at 5 players after the V4 block of 60 cells',
    ids[4 * blockCellCount + largeNightBlockCellCount] ==
        'V5-p5-adult-allBuild',
  );
  check(
    'the players of each cell are 2-8, and 5-8 for V4 and V5',
    cells.every((cell) => cell.players >= 2 && cell.players <= 8) &&
        cells
            .where(
              (cell) =>
                  cell.variant == StudyVariant.v4 ||
                  cell.variant == StudyVariant.v5,
            )
            .every((cell) => cell.players >= 5),
  );
  check(
    'the populations are adult, mixed and kids, and the mixes are strategyMixNames',
    cells.every(
      (cell) =>
          [
            adultPopulation,
            mixedPopulation,
            kidsPopulation,
          ].contains(cell.population) &&
          strategyMixNames.contains(cell.mix),
    ),
  );
  check(
    'every cell has the team chance, nights and seed it was given',
    cells.every(
      (cell) =>
          cell.teamChance == defaultTeamChance &&
          cell.nights == testNights &&
          cell.seed == testSeed,
    ),
  );
}

/// (b) A run writes the CSV (header and 540 rows) and the tables, returns the rows, and is byte-identical on a
/// second run.
void _checkRun(V5Run run, String secondCsv, String secondTables) {
  final rows = runSimV5(run);
  check(
    'runSimV5 returns one stats row per cell',
    rows != null && rows.length == gridCellCount,
  );
  final csvLines = File(run.outPath).readAsLinesSync();
  check(
    'the CSV has the header and 540 rows',
    csvLines.length == gridCellCount + 1,
  );
  check('the CSV header is v5CsvHeader', csvLines.first == v5CsvHeader);
  check('the tables file is written', File(run.tablesPath).existsSync());
  final again = V5Run(
    nights: run.nights,
    seed: run.seed,
    teamChance: run.teamChance,
    outPath: secondCsv,
    tablesPath: secondTables,
  );
  runSimV5(again);
  check(
    'a second run with the same seed writes a byte-identical CSV',
    File(secondCsv).readAsStringSync() == File(run.outPath).readAsStringSync(),
  );
}

/// (c) The option parsing: the defaults, the team chance, and the refusals that give the usage line and exit 2.
void _checkParse() {
  final defaults = parseV5Args([]);
  check(
    'no options give the defaults',
    defaults != null &&
        defaults.nights == defaultNights &&
        defaults.seed == defaultSeed &&
        defaults.teamChance == defaultTeamChance &&
        defaults.outPath == defaultOutPath &&
        defaults.tablesPath == defaultTablesPath,
  );
  check('defaultTeamChance is 0.2, one game in five', defaultTeamChance == 0.2);
  check(
    '--team-chance sets the chance',
    parseV5Args(['--team-chance', '0.5'])?.teamChance == 0.5,
  );
  check('an unknown option is refused', parseV5Args(['--bogus', '1']) == null);
  check('an odd argument count is refused', parseV5Args(['--nights']) == null);
  check(
    'a team chance above 1 is refused',
    parseV5Args(['--team-chance', '1.5']) == null,
  );
  check(
    'a nights count below 1 is refused',
    parseV5Args(['--nights', '0']) == null,
  );
  check(
    'the usage line names the command and its options',
    v5Usage ==
        'usage: dart run tools/sim/run_sim_v5.dart [--nights N] [--seed S] [--team-chance P] '
            '[--out <csv>] [--tables <md>]',
  );
}

/// (d) The tables: the headings in order, every data row begins with a CSV row id, the row counts, and no judgment
/// words.
void _checkTables(V5Run run) {
  final text = File(run.tablesPath).readAsStringSync();
  final lines = text.split('\n');
  final headings = lines.where((line) => line.startsWith('## ')).toList();
  check(
    'the headline tables come first, then one section per variant',
    headings.join('|') == expectedHeadings.join('|'),
  );
  final ids = v5Cells(
    testNights,
    testSeed,
    defaultTeamChance,
  ).map(v5RowId).toSet();
  final firstCells = lines
      .where((line) => line.startsWith('| '))
      .map((line) => line.substring(2).split(' | ').first)
      .where((first) => first != 'row_id' && !first.startsWith('---'))
      .toList();
  check(
    'every table row begins with a CSV row id',
    firstCells.isNotEmpty && firstCells.every(ids.contains),
  );
  final dataRowCount =
      2 * blockCellCount + largeNightBlockCellCount + gridCellCount;
  check(
    'the tables have 105 + 105 + 60 headline rows and 540 cell rows',
    firstCells.length == dataRowCount,
  );
  final lower = text.toLowerCase();
  check(
    'the tables use no words of judgment and no bold',
    ['better', 'best', 'should', '**'].every((word) => !lower.contains(word)),
  );
}

/// (e) The guard: a rule file digest that changes during the run gives null and writes nothing.
void _checkGuard(Directory dir) {
  var calls = 0;
  String changing(List<String> paths) {
    calls += 1;
    return calls == 1 ? 'before' : 'after';
  }

  final guardRun = V5Run(
    nights: testNights,
    seed: testSeed,
    teamChance: defaultTeamChance,
    outPath: '${dir.path}/guard.csv',
    tablesPath: '${dir.path}/guard.md',
  );
  check(
    'a rule file that changes during the run gives null',
    runSimV5(guardRun, digest: changing) == null,
  );
  check(
    'nothing is written when a rule file changed',
    !File(guardRun.outPath).existsSync() &&
        !File(guardRun.tablesPath).existsSync(),
  );
  List<String>? digested;
  String recording(List<String> paths) {
    digested = paths;
    return 'same';
  }

  runSimV5(guardRun, digest: recording);
  check(
    'the guard digests the rule files of v5RuleFiles',
    digested?.join('|') == v5RuleFiles.join('|'),
  );
  check(
    'the real digest reads the rule files it names',
    rulesDigest(v5RuleFiles).length == 16,
  );
}

/// (f) The timing: the full grid at [timingNights] nights, printed as one GRID5 line. It asserts no time.
void _checkTiming() {
  final watch = Stopwatch()..start();
  final grid = [
    for (final cell in v5Cells(timingNights, defaultSeed, defaultTeamChance))
      runV5Cell(cell),
  ];
  watch.stop();
  print('GRID5 ms=${watch.elapsedMilliseconds}');
  check('the timed grid plays every cell', grid.length == gridCellCount);
  check(
    'defaultNights is 100-5000 nights in steps of 100',
    defaultNights >= 100 && defaultNights <= 5000 && defaultNights % 100 == 0,
  );
}
