/// Start time and time to the first game, by the host device's model.
library;

import 'new_game_report_data.dart';
import 'new_game_report_table.dart';

String startSection(NewGameData data) {
  final starts = [
    for (final rec in data.records)
      if (hostModel(rec) case final model? when asMap(rec['start']) != null) (model, asMap(rec['start'])),
  ];
  return groupTable('Start by host device model', 'Device model', 'Starts', groupBy(starts, (s) => s.$1), const [
    'Load s',
    'First game s',
  ], _cells);
}

List<String> _cells(List<(String, Rec?)> group) {
  final starts = [for (final s in group) ?s.$2];
  return [fmt(meanOf(numsOf(starts, 'loadS'))), fmt(meanOf(numsOf(starts, 'firstGameS')))];
}
