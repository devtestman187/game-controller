/// The parties tables of the new game's report: length, finish, where a party
/// ended, ways of playing and the number of players.
library;

import 'new_game_report_data.dart';
import 'new_game_report_table.dart';

/// A party came soon after the one before when its afterS is under this.
const soonAfterS = 600;

/// The four party tables, one blank line apart.
String partiesSection(NewGameData data) {
  final parties = data.parties;
  const note = ['Note'];
  List<String> noteCell(List<NewGameParty> items) => [''];
  return [
    groupTable(
      'Parties by length',
      'Length',
      'Parties',
      groupBy(parties, (p) => p.length ?? unknown),
      const ['Finished', 'Left', 'Closed', 'Soon after (of known)', 'Mean minutes'],
      (items) => [
        _count(items, 'end'),
        _count(items, 'left'),
        _count(items, 'closed'),
        soonCell(items),
        fmt(
          meanOf([
            for (final p in items)
              if (p.durationS != null) p.durationS! / 60,
          ]),
        ),
      ],
    ),
    groupTable(
      'Where parties ended',
      'Ended in',
      'Parties',
      groupBy(parties, (p) => p.endedIn ?? unknown),
      note,
      noteCell,
    ),
    groupTable('Ways of playing', 'Way', 'Parties', groupBy(parties, (p) => p.way ?? unknown), note, noteCell),
    groupTable(
      'Number of players',
      'Players',
      'Parties',
      groupBy(parties, (p) => p.players ?? unknown),
      note,
      noteCell,
    ),
  ].join('\n');
}

/// How many parties ended with [ended] (a party without the key is not in it).
String _count(List<NewGameParty> items, String ended) => '${items.where((p) => p.ended == ended).length}';

/// "soon of known": how many parties with a known afterS came under
/// [soonAfterS] seconds after the one before, out of those known. A party
/// with no afterS (the first one, or not sent) is in neither count.
String soonCell(List<NewGameParty> items) {
  final known = [
    for (final p in items)
      if (p.afterS != null) p.afterS!,
  ];
  final soon = known.where((s) => s < soonAfterS).length;
  return '$soon/${known.length}';
}
