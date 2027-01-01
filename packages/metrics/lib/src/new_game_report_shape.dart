/// The Shape Race table of the new game's report: one row per puzzle.
library;

import 'new_game_report_data.dart';
import 'new_game_report_table.dart';

/// Done is "done of rounds that say", time left is the mean of the rounds
/// that have it, and wrong drops, empty grabs and hints are means over the
/// player entries that have the key. The longest wait is the largest value.
String shapeSection(NewGameData data) {
  final rounds = data.roundsOf('shape');
  return groupTable('Shape Race by puzzle', 'Puzzle', 'Rounds', groupBy(rounds, (r) => r.puzzle ?? unknown), const [
    'Done',
    'Time left s',
    'Wrong drops',
    'Empty grabs',
    'Longest wait s',
    'Hints',
  ], _puzzleCells);
}

List<String> _puzzleCells(List<NewGameRound> rounds) {
  final roundMaps = [for (final r in rounds) r.round];
  final each = [for (final r in rounds) ...r.each];
  final said = [
    for (final r in rounds)
      if (r.round['done'] is bool) r,
  ];
  final done = said.where((r) => r.round['done'] == true).length;
  return [
    said.isEmpty ? '-' : '$done/${said.length}',
    fmt(meanOf(numsOf(roundMaps, 'leftS'))),
    fmt(meanOf(numsOf(each, 'wrong'))),
    fmt(meanOf(numsOf(each, 'emptyGrabs'))),
    fmt(maxOf(numsOf(each, 'idleMaxS'))),
    fmt(meanOf(numsOf(each, 'hints'))),
  ];
}
