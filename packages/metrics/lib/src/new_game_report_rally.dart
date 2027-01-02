/// The Rally tables of the new game's report: places at the finish, and the
/// leads, gaps, gravel, drifts, jumps and obstacles by bump strength.
library;

import 'new_game_report_data.dart';
import 'new_game_report_table.dart';

/// The two Rally tables, one blank line apart. Per-player numbers are means
/// over the player entries that have the key; leads and gaps are means over
/// the rounds that have them.
String rallySection(NewGameData data) {
  final rounds = data.roundsOf('rally');
  final entries = [for (final r in rounds) ...r.each];
  const note = ['Note'];
  return [
    groupTable('Rally places', 'Place', 'Players', groupBy(entries, (e) => asLabel(e['place'])), note, (items) => ['']),
    groupTable('Rally by bump strength', 'Bump', 'Rounds', groupBy(rounds, (r) => r.bump), const [
      'Leads',
      'Gap s',
      'Gravel trips',
      'Gravel s',
      'Drift 1',
      'Drift 2',
      'Jumps',
      'Obstacles',
    ], _bumpCells),
  ].join('\n');
}

List<String> _bumpCells(List<NewGameRound> rounds) {
  final roundMaps = [for (final r in rounds) r.round];
  final each = [for (final r in rounds) ...r.each];
  return [
    fmt(meanOf(numsOf(roundMaps, 'leads'))),
    fmt(meanOf(numsOf(roundMaps, 'gapS'))),
    fmt(meanOf(numsOf(each, 'gravelTrips'))),
    fmt(meanOf(numsOf(each, 'gravelS'))),
    fmt(meanOf(numsOf(each, 'drift1'))),
    fmt(meanOf(numsOf(each, 'drift2'))),
    fmt(meanOf(numsOf(each, 'jumps'))),
    fmt(meanOf(_obstacles(each))),
  ];
}

/// Puddles plus cones per entry, for the entries that have both keys.
List<double> _obstacles(List<Rec> each) => [
  for (final e in each)
    if (asNum(e['puddles']) case final p? when asNum(e['cones']) != null) p + asNum(e['cones'])!,
];
