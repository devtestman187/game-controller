job: remoteshop1a j5a — size split before j5: score_row.dart and city_night.dart move code into part files, no behavior change
stop: no behavior, text or layout change; no new feature; do not add the crown reason (that is j5, the next wave)
read: docs/briefs/templates/COMMON.md · packages/party_host/lib/src/ui/score_row.dart (whole, 369 lines; _name at about :296-320) · packages/party_host/lib/src/city/city_night.dart:1-12 and :296-380 (toJson, tryFromJson) · packages/party_host/lib/src/city/city_night_json.dart (existing helpers) · docs/coding-guidelines.md G3 (file size)
changes: score_row_name.dart · city_night_restore.dart · _ScoreRowName
model: haiku
turns: 45
expected-min: 25
tests-first: exempt a pure move of code into part files; the existing tests of ScoreRow and CityNight are the proof
do:
1 j5 will add about 30 lines to score_row.dart and 4 to city_night.dart; the runner stops a touched lib file over 380 lines. Make room: score_row.dart must end at 340 lines or fewer, city_night.dart at 372 or fewer. Move code as is, no edits to it: `part 'score_row_name.dart';` with `part of 'score_row.dart';` holding `ScoreRow._name` as `extension _ScoreRowName on ScoreRow { ... }` (plus whatever else is cleanly separable, e.g. a big private helper), and for city_night.dart move `tryFromJson` (and its helper bits) into `part 'city_night_restore.dart'` as an extension or a private static helper reachable from the factory; keep the public API (CityNight.tryFromJson, ScoreRow, ScoreRowData, ScoreRowKeys) identical.
2 Run the tests of both: `flutter test packages/party_host/test/score_row_test.dart packages/party_host/test/city/city_night_test.dart packages/party_host/test/city/city_night_save_test.dart` and dart analyze the changed files. Report the new line counts.
allow: packages/party_host/lib/src/ui/score_row.dart · packages/party_host/lib/src/ui/score_row_name.dart · packages/party_host/lib/src/city/city_night.dart · packages/party_host/lib/src/city/city_night_restore.dart
check: format analyze
report: docs/briefs/m17/remoteshop1a/j5a-report.md
