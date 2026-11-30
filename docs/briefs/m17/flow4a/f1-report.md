# flow4a f1 report: test the last stop that cannot run; rewrap comments

## Summary
- New test file `packages/party_host/test/city/city_stop_no_stop_test.dart` with three tests for `CityStopNotifier.run()` when the stop cannot run (rounds null, or every seat away). Lib behaviour is unchanged.
- Comment rewraps to 120 columns in `city_night_save.dart`, `night_flow_provider.dart`, `night_start_screen.dart`.
- `night_save.dart` doc: the "night already over" clause now says "(unless keepOver)". Comments only.
- `tools/mine.sh`: format, analyze and tests passed (`OK 291 tests packages/party_host`; `16 file(s) formatted, 1 package(s) analyzed, 1 package(s) tested`).
- Not done: the "prove it fails without the commitStop lines" step. `city_stop_provider.dart` is outside `allow:`, so I did not edit it, not even temporarily.

## Files changed
- `packages/party_host/test/city/city_stop_no_stop_test.dart` (new): three tests, see below. The formatter rewrapped one long test name.
- `packages/party_host/lib/src/city/city_night_save.dart`: rewrapped the class doc (lines 9-12) and the `load` doc (lines 22-24). Comments only.
- `packages/party_host/lib/src/night/night_flow_provider.dart`: rewrapped the `nightFlowControllerProvider` doc (lines 17-20). Comments only.
- `packages/party_host/lib/src/ui/night_start_screen.dart`: split the City Rush header comment (line 156) over two lines. Comment only.
- `packages/party_host/lib/src/night/night_save.dart`: rewrapped the `load` doc; "a night already over" now reads "is a night already over (unless keepOver)". Comments only.
- `docs/briefs/m17/flow4a/f1-report.md` (this file).

## Tests (new file)
Setup, for each test: a City Rush night (`NightLength.five`, `cityRush: true`), seats `p1` and `p2`, `cityStopRoundsProvider` overridden to `null`, and `_nightWithGames(n)` plays `n` games with `recordRound` and `points {'p1': 3, 'p2': 1}`, `winners {'p1'}`.
1. `the last game's stop, which cannot run, still commits so the final scores can show`: 5 games played; before the run `nightFinalProvider` is false; after `run(5, controller)` `stopCommitted(5)` is true and `nightFinalProvider` is true.
2. `the last game's stop with every seat away, which cannot run, ...`: as 1, but `setAbsent` on `p1` and `p2` first; the same expectations.
3. `a stop after a game before the last one commits nothing`: 4 games played, `run(4, controller)`; `stopCommitted(4)` is false and `nightFinalProvider` is false.

Expected values I computed: last game 5 (`NightLength.five`, 5 rounds), earlier game 4, the last-game commit is `stopCommitted(5)`.

Self-check (review-rules part A):
1. Host setups: only the TV/PC host path is exercised (a `ProviderContainer`, no UI). Covered by all three tests.
2. Kept state: the night is saved through the fake prefs; nothing starts or ends in these tests. Covered by test 1 (no night: `stopCommitted` false before the run).
3. Combinations: pause, host away, get ready, dropped link, results and leaving are not exercised here. Only "every seat away" is: test 2.
4. Folder and allow: only the test folder and the allowed lib files were touched.
5. Stop: `city_stop_provider.dart` was not edited, so the proof of failure was not run (see Questions).
6. Looks: no widgets, so no look checks apply.

## Hand-over
- The `commitStop` proof is open: with `commitStop` removed from `city_stop_provider.dart:118-119` test 1 and test 2 should fail on the `stopCommitted` expectation. Not run; needs someone to do it outside this job, or an allow entry.
- Nothing was deleted.

## Commit message — a draft
Test the last City Rush stop that cannot run; rewrap comments

The last game's stop commits even when no stop can run (no rounds, or every
seat away), so the night's final scores can show. Add tests for that case
and for an earlier game, which commits nothing. Rewrap comments to 120
columns and say "(unless keepOver)" in the night save's load doc. No lib
behaviour change.

## Status row
flow4a f1: done: last-stop no-run commit has tests (3, new file); comments rewrapped. Open: proof that the tests fail without the commitStop lines (city_stop_provider.dart is outside allow).

## Delete
- none

## Questions
1. The proof that the new tests fail without the `commitStop` lines was not run, because `city_stop_provider.dart` is outside `allow:`. Should the runner or a later job do it?
2. The brief's "every seat absent" case is run with `cityStopRoundsProvider` null as well (the brief's words); say if you wanted it with rounds set instead.
