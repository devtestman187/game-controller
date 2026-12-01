## Summary

j5a is a size split with no behaviour, text or layout change. Both files are now under their targets.

Files changed:
- `packages/party_host/lib/src/ui/score_row.dart`: added `part 'score_row_name.dart';`; removed `_name` and `_head` (moved as is). 369 → 333 lines (target 340 or fewer).
- `packages/party_host/lib/src/ui/score_row_name.dart` (new): `part of 'score_row.dart';` and `extension _ScoreRowName on ScoreRow` holding `_name` and `_head`, copied verbatim. 42 lines.
- `packages/party_host/lib/src/city/city_night.dart`: added `part 'city_night_restore.dart';`; `tryFromJson` keeps its doc and signature and now delegates (`=> _restoreNight(json, decider);`); its body moved out. 390 → 352 lines (target 372 or fewer).
- `packages/party_host/lib/src/city/city_night_restore.dart` (new): `part of 'city_night.dart';` and the top-level private `CityNight? _restoreNight(Object? json, ChampionDecider decider)` with the body copied as is (dedented two spaces to top-level, the only edit). 46 lines.

Public API: `CityNight.tryFromJson`, `ScoreRow`, `ScoreRowData`, `ScoreRowKeys` and the top-level constants are unchanged. No import was added to either part file; each uses its library's imports.

Tests run:
- `flutter test` on `score_row_test.dart`, `city_night_test.dart` and `city_night_save_test.dart`: all tests passed (58 tests shown by the runner as passed, `All tests passed!`).
- `tools/mine.sh`: `OK 313 tests packages/party_host`; `RESULT: ok: 10 file(s) formatted, 1 package(s) analyzed, 1 package(s) tested`. The script reports failures only, so a clean analyze of party_host is what it shows.

Decisions:
- Moved `_name` and `_head` (rank plus badge) rather than `_name` alone: `_name` alone (15 lines) would have left score_row.dart at 354, over the 340 target. `_head` calls the class's `_badge`, `_metal` and `_MedalDisc` by name; these resolve in the extension because it is in the same library.
- `_restoreNight` is a top-level private function rather than a static method: a part file cannot hold class members, and a top-level function in the same library can reach the private constructor and fields of `CityNight`.

Line counts after the job:
- score_row.dart 333 (≤ 340), score_row_name.dart 42
- city_night.dart 352 (≤ 372), city_night_restore.dart 46

Self-check (review-rules part A):
1. Host setups: a pure move; no screen behaviour changed. Covered by the existing ScoreRow tests in `score_row_test.dart`, all passing.
2. Kept state: none added. `_restoreNight` does the same field writes as before (`_gamesPlayed`, `_bolts`, `_built`, `_lastPlaces`, `_stopDone`, gate). Covered by `city_night_save_test.dart`, passing.
3. Combinations with pause, away, ready, dropped link, results, leaving: N/A, nothing new is added. Existing suite passes.
4. Stayed in the job's folder and allow list: yes; no other file touched.
5. Stop: none needed.
6. Looks: no look or layout change; no fixed height added. The moved code is byte-for-byte the same widget tree.

## Hand-over

The j5 job can now add about 30 lines to score_row.dart (333 → about 363) and 4 to city_night.dart (352 → about 356); both stay under 380.

## Commit message — a draft

Split score_row and city_night into part files for size

Move ScoreRow's name and head builders into score_row_name.dart, and
CityNight.tryFromJson's reader into city_night_restore.dart. Code is moved
as is; the public API and behaviour are unchanged. Makes room for j5's
crown reason without taking either file past the 380-line limit.

## Status row

remoteshop1a j5a: size split done (score_row.dart 333, city_night.dart 352 lines; no behaviour change; ScoreRow and CityNight tests pass). Open: j5 adds the crown reason to score_row.dart.

## Delete

- none
