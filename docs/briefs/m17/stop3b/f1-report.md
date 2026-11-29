# f1 report: wave 1 review findings in the puzzle night pause tests

## Summary
Fixed the three findings of `wave1-review-report.md` that the brief names (findings 1, 2, 3). No change to
`puzzle_screen.dart` or any other file.

- `packages/party_host/test/puzzle_night_pause_test.dart`
  - Leave test (finding 1, must): replaced. It was a widget test that popped the screen and checked only that
    `pause()` and `resume()` returned true, so it passed with no `PuzzleNightPause` at all. The new test is a plain
    `test` that builds `PuzzleNightPause(controller)`, calls `detach()`, then `controller.pause()`, and expects
    `isPaused` to stay false. Renamed to state the rule: "detach takes the pause out of the night: a later pause does
    not reach it".
  - Resume test (finding 2, should): the drop after resume is now asserted with `closeTo` to
    `timeLeftS - 3 x 100 ms / 1000` = 0.3 s, using a named constant `_resumedFrames = 3`. A catch-up of the paused
    frames would move the value and fail it. Tolerance 1e-9.
  - Added the import `package:party_host/src/night/puzzle_night_pause.dart` (the test uses the class directly).
- `packages/party_host/lib/src/night/puzzle_night_pause.dart`
  - Finding 3 (should): the doc line on the class is wrapped onto two `///` lines, both under 120 columns.
- `docs/briefs/m17/stop3b/f1-report.md`: this report.

Test counts: `tools/mine.sh` reports 162 tests passing in packages/party_host, 10 files formatted, 1 package analyzed.
`dart analyze` on the two changed Dart files: No issues found.

Tests-first check (the brief's requirement for the new assertions): I made `detach()` a no-op for one run. The new leave
test failed there with `Expected: false, Actual: <true>`. I then restored `detach()` to `controller?.removePausable(this)`
and reran; all pass. The temporary edit is gone.

Computed values: the resume test's board-time drop was not printed. It passed against the expected 0.3 s (100 ms x 3
frames) within 1e-9, so the measured drop is 0.3 s.

Self-check (docs/review-rules.md part A):
1. Host setups: these are night-pause unit and widget tests on a TV-host `PuzzleScreen` in a night (`pumpHost`). They do
   not cover "Play on this phone", "Show on this device", a joined phone or an older peer. Not tested on those setups.
2. Kept state: the pause flag starts from `controller.isPaused` and ends with `detach()` or `dispose()`. The leave test
   checks the detached case; the start-paused test checks the start.
3. Combinations with the pause menu, host away, player away, "Get ready", dropped link, results and leaving: only the
   pause menu (through `controller.pause()`/`resume()`) and leaving (the detach test) are covered here. Not covered:
   host away, player away, dropped link, results.
4. Stayed in allow: yes, three files only.
5. Stopped rather than overstepped: nothing stopped. The leave test's screen-pop case was dropped (decision below), not
   moved elsewhere.
6. Looks: no look or layout changed; no fixed pixel height added.

Decisions:
- The brief says "keep the screen-pop case only if it also asserts something observable". I dropped it: the only
  observable it had was that the screen was gone, which does not show removal from the night. The brief's wording
  "replace the leave test's body" also leads there. Consequence: nothing now tests that `PuzzleScreen` calls `detach()`
  when it leaves. See Hand-over.
- Findings 1 says the leave test should go in a new file. The brief allows only the existing test file, so I put it
  there, with `test` instead of `testWidgets` (no widget needed).

## Hand-over
- Open: `PuzzleScreen`'s call to `detach()` on leaving has no test now (see Decisions). A widget test that pops the
  screen and checks `controller.pause()` leaves the pause alone needs an observable: for example a second
  `PuzzleNightPause` that stays registered, or `isPaused` on the screen's own pause object. That is a new job, since the
  brief allows only this test file.
- Not in this job: the tests-first check for the t1a files (wave 1 finding 4) and the other wave 1 findings.

## Commit message
test(party_host): prove detach removes the night pause; resume checks the exact frames

Replace the puzzle night leave test, which passed without a PuzzleNightPause, with a unit test that
detaches and then checks a later night pause does not reach it. The resume test now asserts the
board time drops by the 3 played frames (0.3 s), so a catch-up of the paused frames fails it.
Wrap the long doc line in puzzle_night_pause.dart to two lines. The screen-pop case is dropped,
since it asserted nothing about removal.

## Status row
stop3b wave 1 review findings 1-3 (puzzle night pause tests and doc line): done, tests pass (162 in party_host), the
detach test was checked to fail on a broken detach; open: no test that PuzzleScreen detaches on leaving.

## Delete
- none
