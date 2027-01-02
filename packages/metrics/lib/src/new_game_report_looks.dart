/// The looks players picked (animal, face, hat): one table for each.
library;

import 'new_game_report_data.dart';
import 'new_game_report_table.dart';

/// Each look is one player's look map; a player without the key is left out.
String looksSection(NewGameData data) {
  final looks = [
    for (final rec in data.records)
      for (final p in asRecs(rec['players'])) ?asMap(p['look']),
  ];
  return [
    _table('Animals picked', 'Animal', looks, 'animal'),
    _table('Faces picked', 'Face', looks, 'face'),
    _table('Hats picked', 'Hat', looks, 'hat'),
  ].join('\n\n');
}

String _table(String title, String label, List<Rec> looks, String key) =>
    groupTable(title, label, 'Players', groupBy(looks, (look) => asLabel(look[key])), const ['Note'], (items) => ['']);
