/// Joining: tries and seconds over the players who tried to join, and the
/// reasons a join failed (a count per reason, per player).
library;

import 'new_game_report_data.dart';
import 'new_game_report_table.dart';

String joinSection(NewGameData data) {
  final joins = [
    for (final rec in data.records)
      for (final p in asRecs(rec['players'])) ?asMap(p['join']),
  ];
  final failures = [
    for (final j in joins)
      for (final e in (asMap(j['failed']) ?? const <String, Object?>{}).entries)
        if (asNum(e.value) case final n?) (e.key, n),
  ];
  return [
    groupTable('Joining', 'Group', 'Players', groupBy(joins, (_) => 'all'), const [
      'Mean tries',
      'Mean s',
    ], (items) => [fmt(meanOf(numsOf(items, 'tries'))), fmt(meanOf(numsOf(items, 'tookS')))]),
    groupTable(
      'Join failures by reason',
      'Reason',
      'Players',
      groupBy(failures, (f) => f.$1),
      const ['Failures'],
      (items) => [
        fmt(sumOf([for (final f in items) f.$2])),
      ],
    ),
  ].join('\n\n');
}
