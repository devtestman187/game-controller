# gate3a f1 report
n## Summary

Guard tests of the gate pick now carry a positive control, the timeout test runs the timeout, bare 1000 replaced (f1).

## Files changed
- packages/party_host/test/city/stop_gate_test.dart: positive controls in the five guard tests; the timeout test runs the timeout on a fake clock; `~/ 1000` replaced by `Duration.millisecondsPerSecond`.

## What changed
1. Guard tests (old app, other round, gate placed, kids night, shared place 1): each first builds an unguarded `_rig()` and expects `built.first.setup.title == ShopText.gatePickTitle`, then the guarded rig and expects no pick round. The kids rig uses `control.night.rules.gateGame` instead of the bare 3.
2. "no pick before the time is up" is now a `testWidgets`: it advances the fake clock to `gatePickDuration - 1 ms` (one round still built), then 2 ms more (like stop_controller_test.dart's `_advance`). It expects no gate and the build round started. The new `_advance` and `_pastDeadlineMs = 1` mirror stop_controller_test.dart. The test cancels the controller at its end so no build-round timer is left pending.
3. Both `~/ 1000` now use `Duration.millisecondsPerSecond`.

## Checks
- tools/mine.sh: OK, 13 tests, format and analyze clean.
- I did not run the tests against the old code, which has no pick logic. The controls assert the pick round starts, so a build with no pick logic fails them.

## Computed values
- gatePickDuration = 10 s, so the clock moves 9999 ms, then 2 ms.
- `_pastDeadlineMs` = 1 ms.

## Questions
1. The brief names cases "near :201 and :245" that assert only that the build round starts. At those lines are the cancel test (it picks, then asserts built.length 1) and the short-of-Bolts test (round 1, not a guard test). Neither is a pick-guard test, so I left both alone.

## Commit message
stop_gate_test: guard tests get controls, timeout test times out

Each pick guard test now first proves the pick round starts with the
guard lifted. The no-pick test advances the fake clock by
gatePickDuration instead of closing the round by hand. The bare 1000 is
now Duration.millisecondsPerSecond.

## Status row
gate3a f1: stop_gate_test guard tests have positive controls, the timeout test runs the timeout, the bare 1000 is gone; open: nothing.

## Delete
- none

## Self-check (review-rules part A, added by the driver after review)

1. Setups: test-only change to the gate pick tests; no host variant changed.
2. Kept state: not affected.
3. Pause, host away, "Get ready", a dropped link: not affected.
4. Stayed in the allowed file.
5. No stop was needed.
6. Looks and frames: as the job's tests say (f3 runs every look at the three device sizes); f1 has no UI.
