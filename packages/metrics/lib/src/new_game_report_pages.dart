/// Seconds on each page, by page: the mean and the longest over the parties
/// that say.
library;

import 'new_game_report_data.dart';
import 'new_game_report_table.dart';

String pagesSection(NewGameData data) {
  final seconds = [
    for (final rec in data.records)
      for (final e in (asMap(rec['pages']) ?? const <String, Object?>{}).entries)
        if (asNum(e.value) case final s?) (e.key, s),
  ];
  return groupTable(
    'Seconds on each page',
    'Page',
    'Parties',
    groupBy(seconds, (s) => s.$1),
    const ['Mean s', 'Longest s'],
    (items) => [
      fmt(meanOf([for (final s in items) s.$2])),
      fmt(maxOf([for (final s in items) s.$2])),
    ],
  );
}
