// The tune6 study's night simulator command line: V0, V6 and V7 at 5-8 players (adult, mixed and kids populations; every
// seat mix) with the app's stop. It reuses run_sim_v5.dart's cells, stats and CSV and adds two columns at the end
// (bottom_half_end_distance and comeback_rate) and its own tables. It changes no rule: it fails when a rule file changes
// while it runs. Run from the repository root:
//   dart run tools/sim/run_sim_tune6.dart [--variants v0,v6,v7] [--players 5-8] [--nights N] [--seed S]
//       [--team-chance P] [--out <csv>] [--tables <md>]
import 'dart:io';

import '../../packages/party_host/lib/src/city/rules.dart';
import 'run_sim_v3.dart' show rulesDigest;
import 'night_sim.dart';
import 'run_sim_v5.dart';
import 'sim_report.dart';
import 'strategies.dart';
import 'tune6_stats.dart';
import 'tune6_tables.dart';
import 'v5_stats.dart';
import 'variants.dart';

export 'run_sim_v5.dart' show defaultNights, defaultSeed, defaultTeamChance;
export 'tune6_tables.dart' show Tune6Row, tune6Tables;

/// Where the CSV goes when --out is not given.
const defaultTune6OutPath = 'docs/briefs/m17/tune6/sim-results-tune6.csv';

/// Where the markdown tables go when --tables is not given.
const defaultTune6TablesPath = 'docs/briefs/m17/tune6/sim-tables-tune6.md';

/// The variants of this study in row order.
const tune6Variants = [StudyVariant.v0, StudyVariant.v6, StudyVariant.v7];

/// The usage line, printed with exit code 2 when the arguments are not understood.
const tune6Usage =
    'usage: dart run tools/sim/run_sim_tune6.dart [--variants v0,v6,v7] [--players 5-8] [--nights N] [--seed S] '
    '[--team-chance P] [--out <csv>] [--tables <md>]';

const _options = {
  '--variants',
  '--players',
  '--nights',
  '--seed',
  '--team-chance',
  '--out',
  '--tables',
};

/// The options of one run.
final class Tune6Run {
  /// Creates the options of a run.
  const Tune6Run({
    required this.variants,
    required this.players,
    required this.nights,
    required this.seed,
    required this.teamChance,
    required this.outPath,
    required this.tablesPath,
  });

  /// The variants to play, in the order of [tune6Variants].
  final List<StudyVariant> variants;

  /// The player counts to play (each 5-8).
  final List<int> players;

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
  final run = parseTune6Args(args);
  if (run == null) {
    stderr.writeln(tune6Usage);
    exitCode = 2;
    return;
  }
  final rows = runSimTune6(run);
  if (rows == null) {
    stderr.writeln('rules changed during run');
    exitCode = 1;
    return;
  }
  print('wrote ${run.outPath}');
  print('wrote ${run.tablesPath}');
  print('rows: ${rows.length}');
}

/// The variants a list like `v0,v6` names, in the order of [tune6Variants]; null for an unknown or repeated name.
List<StudyVariant>? _parseVariants(String text) {
  final names = text.split(',');
  final byName = {for (final v in tune6Variants) v.name: v};
  if (names.any((name) => !byName.containsKey(name))) return null;
  if (names.toSet().length != names.length) return null;
  return [
    for (final variant in tune6Variants)
      if (names.contains(variant.name)) variant,
  ];
}

/// The player counts `6` or `5-8` name; null when malformed, backward or outside 5-8 (2-4 players are refused: the
/// study plays 5-8 only).
List<int>? _parsePlayers(String text) {
  final parts = text.split('-');
  if (parts.length > 2) return null;
  final low = int.tryParse(parts.first);
  final high = int.tryParse(parts.last);
  final from = CityRules.standard.largeNightFrom;
  if (low == null || high == null || low > high) return null;
  if (low < from || high > 8) return null;
  return [for (var count = low; count <= high; count++) count];
}

/// The run [args] ask for, or null when an option is unknown, a value is missing or malformed, or out of range.
Tune6Run? parseTune6Args(List<String> args) {
  final values = <String, String>{};
  for (var index = 0; index + 1 < args.length; index += 2) {
    values[args[index]] = args[index + 1];
  }
  if (!args.length.isEven || !values.keys.every(_options.contains)) return null;
  final variants = _parseVariants(values['--variants'] ?? 'v0,v6,v7');
  final players = _parsePlayers(values['--players'] ?? '5-8');
  final nights = int.tryParse(values['--nights'] ?? '$defaultNights');
  final seed = int.tryParse(values['--seed'] ?? '$defaultSeed');
  final chance = double.tryParse(
    values['--team-chance'] ?? '$defaultTeamChance',
  );
  if (variants == null || players == null) return null;
  if (nights == null || nights < 1 || seed == null) return null;
  if (chance == null || !(chance >= 0 && chance <= 1)) return null;
  return Tune6Run(
    variants: variants,
    players: players,
    nights: nights,
    seed: seed,
    teamChance: chance,
    outPath: values['--out'] ?? defaultTune6OutPath,
    tablesPath: values['--tables'] ?? defaultTune6TablesPath,
  );
}

/// The cells of [run] in row order: variant, then players, population and seat mix.
List<V5Cell> tune6Cells(Tune6Run run) => [
  for (final variant in run.variants)
    for (final players in playerCountsOf(variant))
      if (run.players.contains(players))
        for (final population in studyPopulations)
          for (final mix in strategyMixNames)
            V5Cell(
              variant: variant,
              players: players,
              population: population,
              mix: mix,
              nights: run.nights,
              seed: run.seed,
              teamChance: run.teamChance,
            ),
];

/// Plays [cell] once and returns its tune5 stats and the two tune6 stats (road length from the cell's own rules).
Tune6Row runTune6Cell(V5Cell cell) {
  final nights = <NightResult>[];
  final stats = runV5Cell(cell, onNight: nights.add);
  final roadLength = variantRules(
    cell.variant,
    players: cell.players,
    kids: cell.population == kidsPopulation,
  ).city.roadLength;
  return Tune6Row(
    stats,
    bottomHalfEndDistance(nights, roadLength: roadLength),
    comebackRate(nights, roadLength: roadLength),
  );
}

/// The CSV header: the tune5 columns, then the two new ones.
final tune6CsvHeader = '$v5CsvHeader,bottom_half_end_distance,comeback_rate';

/// One CSV line: the tune5 columns exactly as run_sim_v5 writes them, then the two new ones.
String tune6CsvRow(Tune6Row row) =>
    '${v5CsvRow(row.stats)},${row.bottomHalfEndDistance.toStringAsFixed(csvDecimalPlaces)},'
    '${row.comebackRate.toStringAsFixed(csvDecimalPlaces)}';

/// Plays every cell of [run] and writes the CSV and the tables. Returns the rows, or null when a rule file changed during
/// the run (nothing is written then). [digest] gives the digest of the rule files; the default is [rulesDigest].
List<Tune6Row>? runSimTune6(
  Tune6Run run, {
  String Function(List<String> paths) digest = rulesDigest,
}) {
  final before = digest(v5RuleFiles);
  final rows = [for (final cell in tune6Cells(run)) runTune6Cell(cell)];
  if (digest(v5RuleFiles) != before) return null;
  File(run.outPath)
    ..parent.createSync(recursive: true)
    ..writeAsStringSync(
      '$tune6CsvHeader\n${rows.map(tune6CsvRow).join('\n')}\n',
    );
  File(run.tablesPath)
    ..parent.createSync(recursive: true)
    ..writeAsStringSync(tune6Tables(rows));
  return rows;
}
