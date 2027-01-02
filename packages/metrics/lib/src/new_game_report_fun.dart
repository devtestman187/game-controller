/// The answers to "Was that fun?": 3, 2 or 1 per player. Any other value is
/// left out.
library;

import 'new_game_report_data.dart';
import 'new_game_report_table.dart';

String funSection(NewGameData data) {
  final answers = [
    for (final rec in data.records)
      for (final p in asRecs(rec['players']))
        if (asNum(p['fun']) case final v? when v == 1 || v == 2 || v == 3) v.round().toString(),
  ];
  return groupTable('Fun answers', 'Answer', 'Players', groupBy(answers, (a) => a), const ['Note'], (items) => ['']);
}
