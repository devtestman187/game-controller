# tune5 f3 report: the run review's remaining musts

## Summary

- Done: the brokeStops check in `arrival_test.dart` can now fail on an all-broke night (check (i) with a hand-built pair, and check (ii) over the seeds).
- Done: the `tiles_stop` columns of `v5CsvHeader` are built from `CityRules.standard.nightGames` (`v5StopColumns`); the 5-game header text is unchanged.
- Done: a header check in `v5_stats_test.dart`; the report wording in t2a, t2b and t0b; the 120-column wrapping in the four named files.
- Downgraded: the unused import in `run_sim_v5_test.dart` (item 2). `dart analyze tools/sim` reported no issues before the job, and none after it; `sim_report.dart` is used. The import is kept.
- Not run: `bash tools/tests/sim-test.sh` (the brief's step 6). The harness rule for this job is `tools/mine.sh` only, so I ran that instead.

## Files changed

- `tools/sim/arrival_test.dart`: rewrapped the 2-line header comment (over 120); added the helper `brokeShapeOk(List<List<int>> counts, int games)` (false when every count equals `games` in every night); collected `night.brokeStops` per seed; added checks (i) hand-built all-broke → refused, hand-built some-not-broke → accepted, the seeds → no all-broke night; (ii) some seed night has a player below `games` at some stop. The existing checks are kept.
- `tools/sim/v5_stats.dart`: added `final List<String> v5StopColumns` (`tiles_stop1..N`, N = `CityRules.standard.nightGames`); `v5CsvHeader` is now a `final` built from the same text as before plus `...v5StopColumns`; rewrapped 8 comment lines that were over 120.
- `tools/sim/v5_stats_test.dart`: one new check after the tilesPerStop checks: the header's last column is `tiles_stop<N>` and its last N columns are the stop columns; rewrapped 3 lines (2 comments, 1 doc comment).
- `tools/sim/run_sim_v5_test.dart`: rewrapped 5 long lines (2 comments, 2 doc comments, the usage string split by concatenation, same text); no import removed (see Summary).
- `docs/briefs/m17/tune5/t2a-report.md`: the "Update (f3)" line under the title.
- `docs/briefs/m17/tune5/t2b-report.md`: the same "Update (f3)" line under the title.
- `docs/briefs/m17/tune5/t0b-report.md`: the "Note (f3)" line after the Red proof line.
- `docs/briefs/m17/tune5/f3-report.md`: this report.

## Tests first (red step)

- Before the fix, `brokeShapeOk` was a stub returning `true` (the old check's behaviour, which accepts every shape). `tools/mine.sh` gave `FAILED tests tools/sim/arrival_test.dart` and `RESULT: FAILED: 1 check(s) failed`.
- The FAIL line itself is not shown: `mine.sh` prints only the first 8 matching lines of the test output (all PASS/INFO here), so the `FAIL broke: brokeShapeOk refuses a hand-built night where every player is broke at every stop` line was cut off. I could not quote it without running the script directly, which the rules forbid for this job.
- After the real helper went in, `tools/mine.sh` gave `OK tests` for all three touched test files and `RESULT: ok: 4 file(s) formatted, 1 package(s) analyzed, 3 package(s) tested`.

## Computed values for the expectations

- Seeds: 300 (arrival/broke checks), 4 adults per night, `city.nightGames` = 5 games (from `CityRules.standard`, which the new checks read).
- Hand-built all-broke input: `[List.filled(4, 5)]` → `brokeShapeOk` false → the check `!brokeShapeOk(...)` PASS.
- Hand-built passing input: `[[0, 5, 1, 5]]` → `brokeShapeOk` true → PASS.
- The header check: the last column is `tiles_stop5` and the last 5 columns are `tiles_stop1..tiles_stop5`. The header text for 5 games is byte-identical to the old text (the join of the same pieces, with `seats_mixed` followed by a comma and the stop columns).
- The individual values of the seed-based broke checks were not printed by the harness output I saw; I did not compute them by hand.

## Files still over 120 columns

Counted with `grep` for lines of 121 or more characters, in `tools/sim` after the job (dart files):

- `night_sim.dart` 2, `bots.dart` 4, `night_sim_test.dart` 6, `night_types.dart` 1, `plaza_rank.dart` 1, `run_sim_v3.dart` 2, `run_sim_v5.dart` 12, `sim_cell.dart` 1, `sim_report.dart` 7, `sim_rules.dart` 1, `sim_stats.dart` 1, `stop_app.dart` 3, `stop_app_test.dart` 1, `strategies.dart` 2, `strategies_test.dart` 3, `team_round_test.dart` 1, `variants_test.dart` 1.
- Also `tables.sh` 5 (shell, not Dart).
- Clear in the four named files: `arrival_test.dart`, `run_sim_v5_test.dart`, `v5_stats.dart`, `v5_stats_test.dart`.
- The brief's counts differ for several of these (for example `bots` 2 vs 4, `run_sim_v5` 5 vs 12, `sim_report` 5 vs 7). These are my counts from the current files.

## Questions

1. The brief's step 6 asks for `bash tools/tests/sim-test.sh`; I did not run it because the job's harness rule says `tools/mine.sh` only. Should that run be done separately?
2. The FAIL line of the red step could not be shown through `mine.sh` (its 8-line limit). Should the job's red proof use a different route, or may I run the one test file directly?
3. The review's item 2 (unused import) was not an unused import according to the analyzer. Is the review's line 9 reference out of date?

## Suggestions

- `mine.sh` could print FAIL lines first (or all FAIL lines) so a red step is visible without a direct run.
- The remaining long lines are in files outside this job's allow list (`run_sim_v5.dart` has 12); they need their own job.

## Commit message — a draft

tune5 f3: review musts: brokeStops check, header columns, wrapping

The brokeStops check passed when every player was broke at every stop; a
helper now refuses that shape (hand-built cases and over the seeds).
The tiles_stop columns of v5CsvHeader come from CityRules.standard.nightGames
(v5StopColumns), with the same text for 5 games, and a test checks the header.
Wraps long lines in the four touched files; the report wording on
stop_app.dart (t2a, t2b) and the red-run note (t0b) is updated.
The unused-import item is downgraded: the analyzer reports none.

## Status row

tune5 f3: brokeStops check can fail, tiles_stop columns built from nightGames, review wording fixed; done. Open: sim-test.sh not run here (mine.sh only), FAIL line of the red step not shown, 17 other sim files still over 120 columns.

## Delete

- none
