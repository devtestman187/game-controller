/// Controls by device kind: touches, empty taps, near misses, slide-offs and
/// rapid taps, each per 100 touches.
library;

import 'new_game_report_data.dart';
import 'new_game_report_table.dart';

/// A player with its device kind (null when it has none) and its touch map.
class _Who {
  _Who(this.kind, this.touch);

  final String? kind;
  final Rec? touch;
}

String controlsSection(NewGameData data) {
  final who = [
    for (final rec in data.records)
      for (final p in asRecs(rec['players']))
        if (playerKind(rec, p) case final kind?) _Who(kind, asMap(p['touch'])),
  ];
  return groupTable('Controls by device kind', 'Device kind', 'Players', groupBy(who, (w) => w.kind), const [
    'Touches',
    'Empty per 100',
    'Near per 100',
    'Slide per 100',
    'Rapid per 100',
  ], _cells);
}

/// One game of one player: its touches, and its touch map.
typedef _Game = (double, Rec);

List<String> _cells(List<_Who> group) {
  final games = <_Game>[];
  for (final w in group) {
    final touch = w.touch;
    if (touch == null) continue;
    for (final game in touch.values) {
      final g = asMap(game);
      final touches = asNum(g?['touches']);
      if (g != null && touches != null) games.add((touches, g));
    }
  }
  final touches = sumOf([for (final g in games) g.$1]);
  return [
    fmt(touches),
    fmt(_per100(games, 'empty')),
    fmt(_per100(games, 'near')),
    fmt(_per100(games, 'slide')),
    fmt(_per100(games, 'rapid')),
  ];
}

/// The sum of the counts under [key] per 100 touches. Only games whose map
/// under [key] is there count, on both sides of the division.
double? _per100(List<_Game> games, String key) {
  var count = 0.0;
  var touches = 0.0;
  for (final (t, g) in games) {
    final m = asMap(g[key]);
    if (m == null) continue;
    count += [for (final v in m.values) ?asNum(v)].fold(0.0, (a, b) => a + b);
    touches += t;
  }
  return touches == 0 ? null : count * 100 / touches;
}
