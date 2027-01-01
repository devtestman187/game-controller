/// Errors by app version: the party's own errors and the players' errors, by
/// the host's app. A party with no app is left out.
library;

import 'new_game_report_data.dart';
import 'new_game_report_table.dart';

String errorsSection(NewGameData data) {
  final parties = [
    for (final rec in data.records)
      if (hostApp(rec) case final app?) (app, rec),
  ];
  return groupTable(
    'Errors by app version',
    'App',
    'Parties',
    groupBy(parties, (p) => p.$1),
    const ['Party errors', 'Player errors'],
    (items) {
      final recs = [for (final i in items) i.$2];
      final players = [for (final r in recs) ...asRecs(r['players'])];
      return [fmt(sumOf(numsOf(recs, 'errors'))), fmt(sumOf(numsOf(players, 'errors')))];
    },
  );
}
