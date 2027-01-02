/// Late pictures by the host's device model: frames drawn, late frames, the
/// share late, and the worst time of one picture.
library;

import 'new_game_report_data.dart';
import 'new_game_report_table.dart';

/// A round with frames that say how many were drawn, with its host model.
typedef _Round = (String?, Rec);

String picturesSection(NewGameData data) {
  final rounds = <_Round>[
    for (final rec in data.records)
      for (final round in asRecs(rec['rounds']))
        if (asMap(round['frames']) case final f? when asNum(f['drawn']) != null) (hostModel(rec), f),
  ];
  return groupTable('Late pictures by device model', 'Device model', 'Rounds', groupBy(rounds, (r) => r.$1), const [
    'Frames drawn',
    'Late frames',
    'Late %',
    'Worst ms',
  ], _cells);
}

List<String> _cells(List<_Round> group) {
  final frames = [for (final r in group) r.$2];
  // The share late uses only the frames that say how many were late.
  final paired = [
    for (final f in frames)
      if (asNum(f['late']) != null) f,
  ];
  final late = sumOf(numsOf(paired, 'late'));
  final drawn = sumOf(numsOf(paired, 'drawn'));
  return [
    fmt(sumOf(numsOf(frames, 'drawn'))),
    fmt(late),
    fmt(late == null || drawn == null || drawn == 0 ? null : late * 100 / drawn),
    fmt(maxOf(numsOf(frames, 'worstMs'))),
  ];
}
