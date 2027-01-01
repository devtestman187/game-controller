/// Analytics for Thumb Party (PRD v2 M9): the phone's touch counters per
/// mode segment ([SegmentRecorder]), the host's session summary
/// ([SessionCollector]) and the report ([report], [csv]).
///
/// Pure Dart (no Flutter), so it runs in both apps, on the command line and
/// in `dart test`.
library;

export 'src/geometry.dart';
export 'src/host_device_sample.dart';
export 'src/new_game_report.dart';
export 'src/new_game_report_io.dart';
export 'src/paste.dart';
export 'src/report.dart';
export 'src/report_games.dart';
export 'src/report_players.dart';
export 'src/report_rounds.dart';
export 'src/report_table.dart';
export 'src/report_watched.dart';
export 'src/segment.dart';
export 'src/session.dart';
export 'src/session_stats.dart';
export 'src/uploadable.dart';
