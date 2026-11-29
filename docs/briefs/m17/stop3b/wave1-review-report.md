# stop3b wave 1 review: t1a, w2g1, w2h

## Summary
- Verdict: **small fixes**
- Counts: 1 must, 4 should, 5 could
- must: the leaving-the-screen test (`puzzle_night_pause_test.dart:125`) passes on the code before the job and does not observe the removal from the night
- should: the resume test (`puzzle_night_pause_test.dart:107`) would pass if paused time were caught up on resume
- should: `puzzle_screen.dart` has six unrelated doc comments reflowed (`:92`, `:95`, `:108`, `:117`, `:136`), and `:117` lost words

## Findings
- **must** packages/party_host/test/puzzle_night_pause_test.dart:125 The leaving test only checks that `controller.pause()` and `resume()` return true and nothing throws; with no `PuzzleNightPause` at all (the code before the job) it passes, and it never observes the removal from the night's pausables → add a unit test in a new file that builds `PuzzleNightPause(controller)`, calls `detach()`, then `controller.pause()` and asserts `isPaused` stays false.
- **should** packages/party_host/test/puzzle_night_pause_test.dart:107 The resume test asserts only `lessThan` and `greaterThan(0)`, so a board that catches up the 3 paused frames (0.3 s at the 100 ms step) still passes → assert the drop after resume is the 3 played frames, `closeTo` 0.3 s.
- **should** packages/party_host/lib/src/night/puzzle_night_pause.dart:5 The doc line is 121+ columns, over the 120-column limit (dart format does not wrap comments) → wrap it to two `///` lines.
- **should** packages/party_host/lib/src/ui/puzzle_screen.dart:92 Unrelated doc comments were reflowed to fit the line budget (`:92`, `:95`, `:108`, `:117`, `:136`), which the brief's "keep the diff small" did not ask for; `:117` now reads "as finished, or as it stood" and lost "the picture as it was finished" → restore the original wording and line breaks, and settle the 380-line limit as a decision (see below).
- **should** docs/briefs/m17/stop3b/run.log:17 The runner's tests-first check covered only `choice_round_local_test.dart` and `puzzle_night_pause_test.dart`; the t1a tests were added to existing files (`round_result_test.dart`, `match_round_test.dart`), so "fails on the old code" for t1a rests on the worker's report alone → run the same check on those two files.
- **could** packages/connection/test/choice_round_local_test.dart:106 Two tests wait real time (`Future<void>.delayed(_pastGrace)`, 600 ms), against the "no real time in tests" rule; `choice_round_test.dart` does the same, so this follows the file style → move to fake time when this file is next touched.
- **could** packages/connection/test/choice_round_local_test.dart:59 The tests-first "fails" evidence is a whole-file compile error (the old `ChoiceRound` has no `localPlayers` parameter), so no single behaviour test is shown to fail for its own reason → when convenient, check one behaviour test against the guard it names.
- **could** packages/puzzle_game/test/match_round_test.dart:83 The test name "a 1v1 and a 2v2 are team rounds only as far as they split the screen" does not state the rule → rename to "split matches (1v1, 2v2) are team rounds; a solo or one-board team match is not".
- **could** docs/briefs/m17/stop3b/w2h-report.md:26 The self-check skips item 5 (stop rather than overstep), and item 1 names only a TV/PC host, not "Play on this phone" or "Show on this device" → add the missing line and say which host setups the night pause was not tested on.
- **could** docs/briefs/m17/stop3b/t1a-report.md:21 The self-check says the "a result is a value" test covers isTeam; that test does not assert `isTeam` → say it is not covered and that the new tests do.

## Decisions to confirm
- `packages/puzzle_game/lib/src/match.dart:324` `isTeam: format.split` makes a one-board `team` match a solo round (`isTeam` false), so t1b's City night will treat it as solo; the brief asked for this, but confirm the owner wants it.
- `packages/connection/lib/src/choice_round.dart:183` Local players get no `ChoicesEndMessage` either (w2g1 chose this from the title); the brief named only `ChoicesMessage`.
- `packages/connection/lib/src/choice_round.dart:36` `localPlayers` is documented as a subset of `players` but not asserted.
- `packages/party_host/lib/src/ui/puzzle_screen.dart:117` The 380-line limit: the file was already 380 before the job, so restoring the reflowed comments makes it longer than the limit; trimming elsewhere or splitting is a design choice for Claude.
- `packages/party_host/lib/src/ui/puzzle_screen.dart:338` The night pause is ORed with the menu pause (`paused || _nightPause.isPaused`); this is the w2h design, and the test shows it works for the night, not for both at once.

## Could not check
- I ran no checks (read-only job): no `dart analyze`, `dart format`, or tests. Analyzer and test results for the three jobs are as the worker reported and as run.log shows.
- The worker's "6 tests × 2 transports" and "9 tests" (mine.sh) counts were not re-counted by running.
- Whether `PlayView`'s `paused` path stops the clock without catching up on resume was not read (the view file is outside the diff).
- The disposed-notifier assertion claim (`puzzle_night_pause.dart:167` `notifyListeners` after dispose) was judged from Flutter's usual behaviour, not run.
- Per-test failure reasons on the old code: only the runner's file-level result exists in run.log.

## Commit message — a draft
review: stop3b wave 1 (t1a, w2g1, w2h) findings

Read-only review of the three wave 1 jobs against the guidelines, review
rules and their briefs. No code changed. Findings: one test (the night
leave test) does not prove removal from the night; one resume test would
pass with a catch-up; long doc line and reflowed comments in
puzzle_screen.dart; t1a tests-first not run by the runner. Details in
wave1-review-report.md.

## Status row
stop3b wave 1 review: done (read-only; verdict small fixes: 1 must, 4 should, 5 could); open: the must (leave-screen test) and should (resume catch-up test, long doc line, reflowed comments, t1a tests-first check) are for a fix job.

## Delete
- none
