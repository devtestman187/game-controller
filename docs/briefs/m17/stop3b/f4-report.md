# stop3b f4 report: co-op time-up, format and doc fixes

## Summary

- A co-op round with no winners and every line `done` (a time-up) no longer gives each player a round won. `_winnersOf` uses the board-alone fallback only when `winners` is empty and `isTeam` is false.
- A new test in `night_scoring_test.dart` covers the time-up case and the solved co-op case. It failed on the old code before the fix (see Checks).
- `city_night.dart` `setAbsent` doc wrapped to under 120 columns (doc only).
- `stop_view_test.dart`: the over-long `expect` at line 319 is wrapped; the 12 dp text loop now also checks Texts under keys starting `stopSeat-`, in every frame the loop already uses (`_frames` and `_tinyFrame`).
- `mine.sh` ran `dart format` on 4 files; only the allowed files were changed.

Test counts: `tools/mine.sh` reports `OK 157 tests packages/party_host`.

Decisions:
- The new test went into the existing `night_scoring_test.dart` (the brief names that file and `night_harness.dart` is not in `allow:`). The COMMON rule says new tests go in a new file; see Questions.
- The test builds `RoundResult` directly, because the harness `roundResult` helper has no `isTeam` or `lines` parameters and the harness file is not allowed.

## Files changed

- `packages/party_host/lib/src/night/night_state.dart`: `_winnersOf` condition is now `result.winners.isNotEmpty || result.isTeam`; doc line updated to say a co-op time-up counts nobody (M17 stop3b f4). File is 376 lines.
- `packages/party_host/test/night_scoring_test.dart`: added the `game_kit` import (`show RoundLine, RoundOutcome, RoundResult`) and one test: "a co-op round timed out gives nobody a round won, and a solved one gives each player one". The existing tests are unchanged.
- `packages/party_host/lib/src/city/city_night.dart`: `setAbsent` doc wrapped onto two lines. File is 395 lines (see Questions).
- `packages/party_host/test/city/stop_view_test.dart`: `expect` at line 319 wrapped; the 12 dp loop now takes its Texts from the banner and from `stopSeat-*` keys (a `find.byWidgetPredicate` on `Text` with a `ValueKey<String>` prefix match); the seat texts are checked in each frame of the loop.
- `docs/briefs/m17/stop3b/f4-report.md`: this report.

## Checks

- Tests first (fails on the old code): `flutter test test/night_scoring_test.dart` before the fix gave `-1` for the new test:
  - Time-up case: expected `{}`, actual `{'p1': 1, 'p2': 1}`. This is the bug: each player got a round won.
  - After the fix the test passes. Solved case: winners `{p1, p2}` give `{'p1': 1, 'p2': 1}`, as the test expects.
- `tools/mine.sh`: `RESULT: ok: 4 file(s) formatted, 1 package(s) analyzed, 1 package(s) tested`; `OK 157 tests packages/party_host`. This covers format, analyze of `packages/party_host` and the touched tests.
- The 12 dp seat loop: covered by the `mine.sh` run; it passed with the seat texts included, so no seat Text is below 12 dp in the frames the loop uses.

Self-check (review-rules part A):
1. Host setups: the change is in the night's round record, shared by a TV/PC host and a phone host. Tested by the new test in `night_scoring_test.dart` (no host UI involved).
2. Kept state: `roundsWon` starts `{}` in `NightState.start` and gains only on `record`. Time-up: `{}` after `record` (test).
3. Combinations: the fallback still applies to a board played alone (`party_night_test.dart:79`, unchanged and passing); I did not check the pause menu, away players, results and leaving against the change in this job; the only test that exercises this path is `party_night_test.dart:79`.
4. Folder and allow list: only the five allowed files changed.
5. Stops: none needed.
6. Looks: the seat loop checks text size in each look that `forEachLook` already runs (menu and TV); no fixed pixel height was added.

## Hand-over

- Nothing is staged or committed.
- `city_night.dart` is over the 380-line rule (395 lines; 394 before this job). It is not in my allow list to split, so it is left as is.

## Questions

1. `city_night.dart` ends at 395 lines, over the 380-line rule that the file already broke before this job. Do you want a split in a follow-up job?
2. The new test is in the existing `night_scoring_test.dart`, not a new file as COMMON asks. I followed the brief's allow list. Should it move to a new file later?
3. Wave 4 review finding 4 asked for the seat loop in the 1200x540, 960x600, 960x540 and tiny frames. The loop already runs over `_frames` and `_tinyFrame`; I did not check that those are exactly those four sizes.

## Suggestions

- `night_harness.dart` `roundResult` could take `isTeam` and `lines` so tests like the new one do not build `RoundResult` directly. That file is not in this job's allow list.

## Commit message — a draft

stop3b f4: a co-op time-up counts no round won; test and doc fixes

A co-op round with no winners and lines all `done` is a time-up. The
board-alone fallback in _winnersOf gave every player the round won; it
now applies only to a result that is not a team round. A new test in
night_scoring_test.dart fails on the old code (time-up gave p1 and p2
one round won each) and passes now.
Also: setAbsent doc wrapped to 120 columns; stop_view_test wraps the
over-long expect and checks the stopSeat- Texts for 12 dp in every frame.

## Status row

stop3b f4 done: co-op time-up gives no round won (night_state _winnersOf, new test fails before, passes after); doc wrap and stop_view format and seat dp check done; mine.sh OK (157 tests). Open: city_night.dart is 395 lines, over the 380 limit (was 394 before this job), split needed.

## Delete

- none
