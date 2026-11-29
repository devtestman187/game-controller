# gate3a co: co-op puzzle round says "Board solved!" or "Time's up!"

## Summary

A co-op puzzle round (format team, everyone on one board) now headlines the results card
as `Board solved!` when the board is finished, and `Time's up!` when it runs out of time.
The host log line uses the same words: `Round ended: Board solved! (T s)` or `Round ended: Time's up!`.
The stored `RoundResult.draw`, the payouts in `city_night_provider.dart`, the Bumper arena
screens and the phone text are not touched.

Changes:

- `HostText.boardSolved = 'Board solved!'` added (new string).
- `_resultsHead` (puzzle_screen_widgets.dart): for a one-board round, unfinished gives `timeUp`
  (caution colour); finished gives `boardSolved` when the format is team, `done` otherwise
  (good colour). The split (race) path is unchanged. The log line already reads `_resultsHead`.
- The timed-out co-op card shows no crown (asserted on `NightCrown` and keys containing `arenaCrown`).

Tests seen:

- Tests-first run: the new test file failed to compile because `HostText.boardSolved` did not exist yet
  (new strings are exempt from tests-first, per the brief). I did not separately observe the behavioural
  failure on the old code before the change.
- Final `tools/mine.sh`: `OK 24 tests packages/party_host`, `RESULT: ok`.

Computed values (from the test run, not hand-computed):

- The log's time suffix is taken from `match.result!.sides[PuzzleSide.left]!.timeS`, formatted to one
  decimal. The test computes it at run time; I did not record the number.
- The timed-out round is driven by pumping 1 s of test-clock time per step while
  `match.gameOf(PuzzleSide.left).timeLeftS > 0`, then `endRound` (3 × 16 ms, then the 2.5 s celebration step).
  The number of steps is the house puzzle's time limit; not recorded.

## Self-check (docs/review-rules.md part A)

1. Host setups: the co-op round is a PuzzleScreen on one board (teams p1 and p2 on the left) under the
   host; covered by `puzzle_coop_results_test.dart` and `round_log_test.dart`. No TV/phone-only path
   changed, because `_resultsHead` is only reached from the host results.
2. Kept state: none added. Nothing starts or ends that was not already there.
3. Combinations: the pause menu, host away, player away, Get ready, dropped link, results and leaving
   take the same code path as before; only the headline text and colour differ for team rounds.
   The solo test in `puzzle_coop_results_test.dart` ("Done!") keeps the old result.
4. Scope: only the files in `allow:` changed.
5. Stops: none.
6. Looks: the headline is a text in an existing chip; no size or layout changed, so no new
   menu/TV look was needed. No fixed pixel height was added.

## Files changed

- `packages/party_host/lib/src/text/host_text.dart`: `boardSolved` added with a comment.
- `packages/party_host/lib/src/ui/puzzle_screen_widgets.dart`: `_resultsHead` gives `boardSolved` for a
  finished team round; doc comment updated.
- `packages/party_host/test/puzzle_coop_results_test.dart` (NEW): co-op solved headline, co-op time-out
  headline with no crown, solo still `Done!`.
- `packages/party_host/test/round_log_test.dart`: `dart:math` import; `openCoOpLogged` helper; two tests
  (co-op solved log line with time, co-op time-out log line never `Draw!` or `Done!`); removed the
  `flutter/foundation.dart` import that analyze flagged as unnecessary (it was already redundant with
  `material.dart`).
- `packages/party_host/test/host_text_test.dart`: one test asserting the two co-op/time-out strings.
- `docs/briefs/m17/gate3a/co-report.md` (this file).

## Questions and suggestions

1. The team round is pushed directly as a `PuzzleScreen` with `teams: {p1: left, p2: left}`, as the
   results tests do. I did not check that two phones joining the same side in the join screen produce
   a team round; if that is a real path, a test through the join flow would be better.
2. `puzzle_results_test.dart` was not extended; the new file copies its rig.
3. The brief's `tools/mine.sh` run also formatted the changed files; no other content change came from it.

## Commit message — a draft

Co-op puzzle results say Board solved! or Time's up!

A co-op board (format team, everyone on one board) headlines the results
card and the host log as "Board solved!" when it is finished, instead of
"Done!", and as "Time's up!" when it runs out of time. Solo and race rounds
are unchanged; the stored draw value, payouts and phone text are unchanged.

## Status row

gate3a co: co-op results headline and log line say "Board solved!" or "Time's up!" (done, tests pass); open: the join flow for two phones on one side is not tested end to end.

## Delete

- none
