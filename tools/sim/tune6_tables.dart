/// The tune6 study's markdown tables: the V0, V6 and V7 ranges over the seat mixes (as tune5's REPORT writes them) and
/// the paired differences V6 - V0 and V7 - V0 per cell (same seeds, same nights). Plain numbers only.
import 'sim_report.dart';
import 'v5_stats.dart';
import 'variants.dart';

/// One cell's stats (the tune5 ones) and the two tune6 stats over the same nights.
final class Tune6Row {
  /// Creates a row.
  const Tune6Row(this.stats, this.bottomHalfEndDistance, this.comebackRate);

  /// The tune5 stats of the cell.
  final V5Stats stats;

  /// The mean road tiles left at the end over the bottom-half players.
  final double bottomHalfEndDistance;

  /// The share of nights with a comeback.
  final double comebackRate;
}

/// A metric of the tables: its short name (as in tune5's REPORT where it has one) and where a row holds it.
typedef _Metric = ({String name, double Function(Tune6Row row) of});

final List<_Metric> _metrics = [
  (name: 'cpr', of: (row) => row.stats.championPlaza),
  (name: 'scr', of: (row) => row.stats.sharedCrowns),
  (name: 'brk', of: (row) => row.stats.brokeRate),
  (name: 'bhd', of: (row) => row.bottomHalfEndDistance),
  (name: 'cbk', of: (row) => row.comebackRate),
];

/// The short code of each seat mix, as tune5's REPORT writes it.
const _mixCodes = {
  'allBuild': 'Bu',
  'allSave': 'Sa',
  'allMixed': 'Mx',
  'seat2': 's2',
  'seat3': 's3',
};

String _num(double value) => value.toStringAsFixed(csvDecimalPlaces);

/// A difference to [csvDecimalPlaces] decimals, with a sign only when it is not zero at that precision.
String _diff(double value) {
  final text = value.toStringAsFixed(csvDecimalPlaces);
  return double.parse(text) == 0 ? _num(0) : text;
}

/// The row of [variant] in the same (players, population, mix) cell as [cell]; null when it was not played.
Tune6Row? _sameCell(List<Tune6Row> rows, StudyVariant variant, V5Cell cell) {
  for (final row in rows) {
    final other = row.stats.cell;
    if (other.variant == variant &&
        other.players == cell.players &&
        other.population == cell.population &&
        other.mix == cell.mix) {
      return row;
    }
  }
  return null;
}

/// The tables of [rows]: the title and header block, the ranges over the mixes, and one paired section per V6 or V7 that
/// was played with V0.
String tune6Tables(List<Tune6Row> rows) {
  final first = rows.first.stats.cell;
  final variants = {for (final row in rows) row.stats.cell.variant};
  return [
    '# Tune6 study: night simulator tables',
    '',
    'Seed ${first.seed}, ${first.nights} nights per cell, team chance ${first.teamChance}.',
    'Metrics: cpr = champion reaches the Plaza, scr = shared crowns, brk = broke rate (stops where a player could not '
        'afford a tile), bhd = bottom-half end distance (mean road tiles left to the Plaza for the bottom half at the '
        'end), cbk = comeback rate (nights where a bottom-half player after game 2 ends in the top half).',
    'A range lo[X]-hi[Y] is the lowest and the highest value over the five seat mixes; the code says which mix gave it '
        '(Bu allBuild, Sa allSave, Mx allMixed, s2 seat2, s3 seat3). Shares are between 0 and 1.',
    '',
    _ranges(rows),
    for (final variant in [StudyVariant.v6, StudyVariant.v7])
      if (variants.contains(variant) && variants.contains(StudyVariant.v0))
        _paired(rows, variant),
  ].join('\n');
}

/// One line per (population, players, variant): each metric's range over the mixes.
String _ranges(List<Tune6Row> rows) {
  final lines = <String>[];
  final keys = <String>{};
  for (final row in rows) {
    final cell = row.stats.cell;
    if (!keys.add('${cell.population}|${cell.players}|${cell.variant.name}')) {
      continue;
    }
    final group = [
      for (final other in rows)
        if (other.stats.cell.variant == cell.variant &&
            other.stats.cell.population == cell.population &&
            other.stats.cell.players == cell.players)
          other,
    ];
    final parts = [
      for (final metric in _metrics) '${metric.name} ${_range(group, metric)}',
    ];
    lines.add(
      '- ${variantNames[cell.variant]} ${cell.population} p${cell.players}: ${parts.join('; ')}',
    );
  }
  return '## Ranges over the mixes\n\n${lines.join('\n')}\n';
}

/// The `lo[X]-hi[Y]` range of [metric] over [group] (the first mix wins a tie).
String _range(List<Tune6Row> group, _Metric metric) {
  var low = group.first;
  var high = group.first;
  for (final row in group) {
    if (metric.of(row) < metric.of(low)) low = row;
    if (metric.of(row) > metric.of(high)) high = row;
  }
  String part(Tune6Row row) =>
      '${_num(metric.of(row))}[${_mixCodes[row.stats.cell.mix]}]';
  return '${part(low)}-${part(high)}';
}

/// The paired differences [variant] minus V0, one table line per cell of [variant].
String _paired(List<Tune6Row> rows, StudyVariant variant) {
  final lines = [
    '| row_id | row_id_v0 | ${[for (final m in _metrics) 'd_${m.name}'].join(' | ')} |',
    '|${' --- |' * (2 + _metrics.length)}',
  ];
  for (final row in rows.where((r) => r.stats.cell.variant == variant)) {
    final v0 = _sameCell(rows, StudyVariant.v0, row.stats.cell);
    if (v0 == null) continue;
    lines.add(
      '| ${v5RowId(row.stats.cell)} | ${v5RowId(v0.stats.cell)} | '
      '${[for (final m in _metrics) _diff(m.of(row) - m.of(v0))].join(' | ')} |',
    );
  }
  return '\n## Paired differences ${variantNames[variant]} - V0\n\n'
      '${lines.join('\n')}\n';
}
