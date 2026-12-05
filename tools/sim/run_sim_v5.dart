// The tune5 study's night simulator command line: every study cell (V0, V1, V2 and B at 2-8 players, V4 and V5 at 5-8
// players; adult, mixed and kids populations; every seat mix) with the app's stop. One CSV row per cell and markdown
// tables of the headlines. It changes no rule: it fails when a rule file changes while it runs. Run from the repository
// root:
//   dart run tools/sim/run_sim_v5.dart [--nights N] [--seed S] [--team-chance P] [--out <csv>] [--tables <md>]
import 'dart:io';

import '../../packages/party_host/lib/src/city/rules.dart';
import 'run_sim_v3.dart' show rulesDigest;
import 'sim_report.dart';
import 'strategies.dart';
import 'v5_stats.dart';
import 'variants.dart';

/// Nights per cell when --nights is not given. The GRID5 timing (run_sim_v5_test.dart) would allow more than 5000 nights
/// in about 20 minutes, so the 5000 cap sets this value.
const defaultNights = 5000;

/// Seed of the first night when --seed is not given.
const defaultSeed = 17;

/// The chance that a game is a team round when --team-chance is not given: one game in five. A named assumption of the
/// study: the app does not say how often a team round comes.
const defaultTeamChance = 0.2;

/// Where the CSV goes when --out is not given.
const defaultOutPath = 'docs/briefs/m17/tune5/sim-results-v5.csv';

/// Where the markdown tables go when --tables is not given.
const defaultTablesPath = 'docs/briefs/m17/tune5/sim-tables-v5.md';

/// The options this command line knows; each takes one value.
const knownOptions = {
  '--nights',
  '--seed',
  '--team-chance',
  '--out',
  '--tables',
};

/// The usage line, printed with exit code 2 when the arguments are not understood.
const v5Usage =
    'usage: dart run tools/sim/run_sim_v5.dart [--nights N] [--seed S] [--team-chance P] [--out <csv>] [--tables <md>]';

/// The files that hold the rules under test: the shipping night, the sim's rules, the study's variants and its
/// strategies. Their bytes must be the same before and after a run.
const v5RuleFiles = [
  'packages/party_host/lib/src/city/rules.dart',
  'tools/sim/sim_rules.dart',
  'tools/sim/variants.dart',
  'tools/sim/strategies.dart',
];

/// The variants in row order. V4 and V5 play 5-8 players only ([playerCountsOf]).
const _variantOrder = [
  StudyVariant.v0,
  StudyVariant.v1,
  StudyVariant.v2,
  StudyVariant.b,
  StudyVariant.v4,
  StudyVariant.v5,
];

/// The populations in row order.
const studyPopulations = [adultPopulation, mixedPopulation, kidsPopulation];

/// The options of one run: the nights per cell, the first night's seed, the team-round chance and the two output paths.
final class V5Run {
  /// Creates the options of a run.
  const V5Run({
    required this.nights,
    required this.seed,
    required this.teamChance,
    required this.outPath,
    required this.tablesPath,
  });

  /// The nights per cell.
  final int nights;

  /// The seed of the first night.
  final int seed;

  /// The chance that each game is a team round, from 0 to 1.
  final double teamChance;

  /// Where the CSV is written.
  final String outPath;

  /// Where the markdown tables are written.
  final String tablesPath;
}

void main(List<String> args) {
  final run = parseV5Args(args);
  if (run == null) {
    stderr.writeln(v5Usage);
    exitCode = 2;
    return;
  }
  final rows = runSimV5(run);
  if (rows == null) {
    stderr.writeln('rules changed during run');
    exitCode = 1;
    return;
  }
  print('wrote ${run.outPath}');
  print('wrote ${run.tablesPath}');
  print('rows: ${rows.length}');
}

/// The run [args] ask for, or null when an option is unknown, a value is missing or malformed, or the team chance is not
/// between 0 and 1.
V5Run? parseV5Args(List<String> args) {
  final values = <String, String>{};
  for (var index = 0; index + 1 < args.length; index += 2) {
    values[args[index]] = args[index + 1];
  }
  final nights = int.tryParse(values['--nights'] ?? '$defaultNights');
  final seed = int.tryParse(values['--seed'] ?? '$defaultSeed');
  final teamChance = double.tryParse(
    values['--team-chance'] ?? '$defaultTeamChance',
  );
  final wellFormed =
      args.length.isEven && values.keys.every(knownOptions.contains);
  if (!wellFormed || nights == null || nights < 1 || seed == null) return null;
  if (teamChance == null || !(teamChance >= 0 && teamChance <= 1)) return null;
  return V5Run(
    nights: nights,
    seed: seed,
    teamChance: teamChance,
    outPath: values['--out'] ?? defaultOutPath,
    tablesPath: values['--tables'] ?? defaultTablesPath,
  );
}

/// The player counts a variant plays: 2-8, or 5-8 for the large-night variants (V4, V5, V6 and V7).
List<int> playerCountsOf(StudyVariant variant) {
  final largeNightOnly = const {
    StudyVariant.v4,
    StudyVariant.v5,
    StudyVariant.v6,
    StudyVariant.v7,
  }.contains(variant);
  return [
    for (final players in matrixPlayerCounts)
      if (!largeNightOnly || players >= CityRules.standard.largeNightFrom)
        players,
  ];
}

/// The grid of the study in row order: variant, then players, population and seat mix, each with the given nights, seed
/// and team chance.
List<V5Cell> v5Cells(int nights, int seed, double teamChance) => [
  for (final variant in _variantOrder)
    for (final players in playerCountsOf(variant))
      for (final population in studyPopulations)
        for (final mix in strategyMixNames)
          V5Cell(
            variant: variant,
            players: players,
            population: population,
            mix: mix,
            nights: nights,
            seed: seed,
            teamChance: teamChance,
          ),
];

/// Plays every cell of [run] and writes the CSV and the tables. Returns the rows, or null when a rule file changed during
/// the run (nothing is written then). [digest] gives the digest of the rule files; the default is [rulesDigest].
List<V5Stats>? runSimV5(
  V5Run run, {
  String Function(List<String> paths) digest = rulesDigest,
}) {
  final before = digest(v5RuleFiles);
  final rows = [
    for (final cell in v5Cells(run.nights, run.seed, run.teamChance))
      runV5Cell(cell),
  ];
  if (digest(v5RuleFiles) != before) return null;
  File(run.outPath)
    ..parent.createSync(recursive: true)
    ..writeAsStringSync('$v5CsvHeader\n${rows.map(v5CsvRow).join('\n')}\n');
  File(run.tablesPath)
    ..parent.createSync(recursive: true)
    ..writeAsStringSync(v5Tables(rows));
  return rows;
}

/// The markdown tables of [rows]: the three headline sections, then one section per variant with every cell. Each table
/// row begins with its CSV row id; plain numbers only.
String v5Tables(List<V5Stats> rows) => [
  _intro(rows.first.cell),
  _v0VsB(rows),
  _v0VsV3(rows),
  _largeNightSection(rows),
  for (final variant in _variantOrder) _variantSection(rows, variant),
].join();

/// The title and the header block: seed, nights, team chance and the assumptions the numbers rest on.
String _intro(V5Cell cell) => [
  '# Tune5 study: night simulator tables',
  '',
  'Seed ${cell.seed}, ${cell.nights} nights per cell, team chance ${cell.teamChance} (the default is one game in five, '
      'a named assumption of the study).',
  'Assumptions: bots are the old childBot and adultBot guesses (bots.dart); strategies as in strategies.dart; no early '
      'End night by the host; a present seat always locks in (no 30 s default); team rounds as in the t1b report.',
  'Shares are between 0 and 1. The tile spread and players_at_plaza are means over the nights.',
  'Each table row begins with its CSV row id; the headline tables then give the id of the compared cell.',
  '',
  '',
].join('\n');

/// One section: its heading, a blank line, the table and a blank line after it.
String _section(String heading, List<String> tableLines) =>
    '## $heading\n\n${tableLines.join('\n')}\n\n';

/// A markdown table header line and its divider for [columns].
List<String> _tableHead(List<String> columns) => [
  _tableLine(columns),
  '|${' --- |' * columns.length}',
];

/// One markdown table line of [cells].
String _tableLine(List<String> cells) => '| ${cells.join(' | ')} |';

/// A share or mean to [csvDecimalPlaces] decimals.
String _num(double value) => value.toStringAsFixed(csvDecimalPlaces);

/// The stats of the cell of [variant] that has the same players, population and mix as [cell]. The grid has one such cell.
V5Stats _sameCell(List<V5Stats> rows, StudyVariant variant, V5Cell cell) =>
    rows.firstWhere(
      (row) =>
          row.cell.variant == variant &&
          row.cell.players == cell.players &&
          row.cell.population == cell.population &&
          row.cell.mix == cell.mix,
    );

/// V0 against B, per (players, population, mix): champion Plaza, Bolts decide, shared crowns and tile spread.
String _v0VsB(List<V5Stats> rows) {
  final lines = [
    ..._tableHead([
      'row_id',
      'row_id_b',
      'champion_plaza_v0',
      'champion_plaza_b',
      'bolts_decide_v0',
      'bolts_decide_b',
      'shared_crowns_v0',
      'shared_crowns_b',
      'tile_spread_v0',
      'tile_spread_b',
    ]),
  ];
  for (final v0 in rows.where((row) => row.cell.variant == StudyVariant.v0)) {
    final b = _sameCell(rows, StudyVariant.b, v0.cell);
    lines.add(
      _tableLine([
        v5RowId(v0.cell),
        v5RowId(b.cell),
        _num(v0.championPlaza),
        _num(b.championPlaza),
        _num(v0.boltsDecide),
        _num(b.boltsDecide),
        _num(v0.sharedCrowns),
        _num(b.sharedCrowns),
        _num(v0.spread),
        _num(b.spread),
      ]),
    );
  }
  return _section('V0 vs B', lines);
}

/// V0 against V3: the share of nights where the V0 champions differ from the V3 champions, per V0 cell.
String _v0VsV3(List<V5Stats> rows) {
  final lines = [
    ..._tableHead(['row_id', 'v3_differs_rate']),
  ];
  for (final v0 in rows.where((row) => row.cell.variant == StudyVariant.v0)) {
    lines.add(_tableLine([v5RowId(v0.cell), _num(v0.v3Differs)]));
  }
  return _section('V0 vs V3', lines);
}

/// V0, V4 and V5 at 5-8 players, per (players, population, mix): champion Plaza, players at Plaza, tile spread and broke.
String _largeNightSection(List<V5Stats> rows) {
  const metrics = [
    'champion_plaza',
    'players_at_plaza',
    'tile_spread',
    'broke_rate',
  ];
  const labels = ['v0', 'v4', 'v5'];
  final lines = [
    ..._tableHead([
      'row_id',
      'row_id_v4',
      'row_id_v5',
      for (final metric in metrics)
        for (final label in labels) '${metric}_$label',
    ]),
  ];
  final largeNight = rows.where(
    (row) =>
        row.cell.variant == StudyVariant.v0 &&
        row.cell.players >= CityRules.standard.largeNightFrom,
  );
  for (final v0 in largeNight) {
    final trio = [
      v0,
      _sameCell(rows, StudyVariant.v4, v0.cell),
      _sameCell(rows, StudyVariant.v5, v0.cell),
    ];
    lines.add(
      _tableLine([
        v5RowId(trio[0].cell),
        v5RowId(trio[1].cell),
        v5RowId(trio[2].cell),
        for (final stats in trio) _num(stats.championPlaza),
        for (final stats in trio) _num(stats.playersAtPlaza),
        for (final stats in trio) _num(stats.spread),
        for (final stats in trio) _num(stats.brokeRate),
      ]),
    );
  }
  return _section('5-8 players: V0, V4, V5', lines);
}

/// Every cell of [variant], one line each, with its players, population, mix and metrics.
String _variantSection(List<V5Stats> rows, StudyVariant variant) {
  final lines = [
    ..._tableHead([
      'row_id',
      'players',
      'population',
      'mix',
      'nights',
      'champion_plaza',
      'players_at_plaza',
      'tile_spread',
      'bolts_decide',
      'v3_differs',
      'shared_crowns',
      'broke_rate',
      'team_rounds_per_night',
    ]),
  ];
  for (final stats in rows.where((row) => row.cell.variant == variant)) {
    final cell = stats.cell;
    lines.add(
      _tableLine([
        v5RowId(cell),
        '${cell.players}',
        cell.population,
        cell.mix,
        '${cell.nights}',
        _num(stats.championPlaza),
        _num(stats.playersAtPlaza),
        _num(stats.spread),
        _num(stats.boltsDecide),
        _num(stats.v3Differs),
        _num(stats.sharedCrowns),
        _num(stats.brokeRate),
        _num(stats.teamRoundsPerNight),
      ]),
    );
  }
  return _section(
    'Every cell: ${variantNames[variant] ?? variant.name}',
    lines,
  );
}
