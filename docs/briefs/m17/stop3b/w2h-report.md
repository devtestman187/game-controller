# stop3b w2h report

## Files changed
- `packages/party_host/lib/src/night/puzzle_night_pause.dart` (new): `PuzzleNightPause`, a `ChangeNotifier` and `NightPausable`. It adds itself to the night's controller (null means no night), starts paused when the night is paused, and `dispose()` calls `detach()`, which removes it.
- `packages/party_host/lib/src/ui/puzzle_screen.dart`: creates it in `initState`, rebuilds on change, disposes it in `dispose`. It passes `paused || _nightPause.isPaused` to `PuzzlePlayView` and `PresentConfetti`. The file ended at 380 lines before the job. To stay at 380 or under, I merged some multi-line doc comments into fewer lines and removed one duplicate comment in `initState`.
- `packages/party_host/test/puzzle_night_pause_test.dart` (new): 4 tests.

## Tests and computed values
- A real `NightFlowController(rounds: 2)` with `begin()` and `startNow()` stands in for a night in its round stage. It is injected through `nightFlowControllerProvider.overrideWithValue`.
- The screen hands the round `puzzleSettingsProvider`, which overwrites the match's own settings (`match.dart:199`). So the test overrides that provider with `Chaos.party` to switch the present on.
- The frame step is 100 ms, which is `GameSession.maxCatchUpS`. A longer step is clamped, so the clock would run slow.
- `_untilPresent` pumps up to `FuseParams.startDelayS` × 1000 / step × 2 = 400 frames, which is 40 s of play. The first present comes at about 20 s.
- Fuse and board time are read from `match.present.fuseMs` and `match.sides.first.game.timeLeftS`. The only fuse number used is `FuseParams.startFuseMs`, as an upper bound.
- Observed: after 400 frames the board time was 79.9 of 120. This was before the settings override, so the present was off and never came.
- Tests:
  1. Pause: 6 frames pass and the board time and fuse are unchanged.
  2. Resume: both decrease, and the board time stays above 0.
  3. A round opened while the night is paused does not run, and the resume starts it.
  4. After the screen pops, `pause()` and `resume()` on the controller still return true and raise no exception.

## Self-check
1. Host setups: only the TV/PC-style host with a night controller is tested. The null-controller case (a round outside a night) is covered by the existing puzzle screen tests, which pass.
2. The pause starts and ends with the controller's `pause()` and `resume()`. When nothing is going on, it has no effect.
3. The existing `Pausable` menu pause is combined with the night's pause by OR. Away players, "Get ready" and the results are not touched.
4. Everything stays in the allowed files.
6. No layout change.

## Questions
- Test 4 only shows that nothing throws after leaving. It cannot see the controller's private pausable list.
- `puzzle_screen.dart` was 380 lines before the job. The comment merges are not part of the task but keep the file at 380 or under.

## Commit message
stop3b w2h: night pause stops the puzzle round and present fuse

PuzzleNightPause joins the puzzle round to the night's pause. The board time
and the present fuse stand still while the night is paused. Resume carries
them on from where they stood. A round opened during a pause starts paused.
The screen detaches on leaving.

## Status row
w2h done: the night's pause stops and restarts the puzzle round and the present fuse (4 tests); no open items.

## Delete
- none
