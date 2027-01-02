/// Scenes shown and skipped, by scene. A party counts for a scene only when
/// both of its numbers are there.
library;

import 'new_game_report_data.dart';
import 'new_game_report_table.dart';

/// One party's scene: its name, shown and skipped counts.
typedef _Scene = (String, double, double);

String scenesSection(NewGameData data) {
  final scenes = [
    for (final rec in data.records)
      for (final e in (asMap(rec['scenes']) ?? const <String, Object?>{}).entries) ?_scene(e.key, e.value),
  ];
  return groupTable('Scenes shown and skipped', 'Scene', 'Parties', groupBy(scenes, (s) => s.$1), const [
    'Shown',
    'Skipped',
    'Skipped %',
  ], _cells);
}

_Scene? _scene(String name, Object? v) {
  final m = asMap(v);
  final shown = asNum(m?['shown']);
  final skipped = asNum(m?['skipped']);
  return m == null || shown == null || skipped == null ? null : (name, shown, skipped);
}

List<String> _cells(List<_Scene> group) {
  final shown = sumOf([for (final s in group) s.$2]);
  final skipped = sumOf([for (final s in group) s.$3]);
  final share = shown == null || skipped == null || shown + skipped == 0 ? null : skipped * 100 / (shown + skipped);
  return [fmt(shown), fmt(skipped), fmt(share)];
}
