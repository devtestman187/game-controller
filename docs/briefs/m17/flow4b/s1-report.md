# flow4b s1 — report

## Summary

Done: the pure reveal steps (one tile per step, round-robin by seat, overtakes named), the reveal hold computed from them, and the stop state carrying the board before and after the stop. No widget, view or panel change; no protocol, wire or snapshot change.

Files changed:
- `packages/party_host/lib/src/city/stop_reveal_steps.dart` (new): constants `revealStartMs` 400, `revealStepMs` 600, `revealOvertakeExtraMs` 900, `revealSettleMs` 2000, `revealCapMs` 20000; `RevealStep`; `revealSteps`; `revealHoldFor`.
- `packages/party_host/lib/src/night/city_stop_provider.dart`: `CityStopState` gets optional `before`/`after` (set only with a reveal); `run()` captures `before` ahead of the picks and `after` after `commitStop`; the fixed 3 s hold is replaced by `max(3000 ms, revealHoldFor(steps))`; `_revealHoldS` becomes `_revealHoldMinMs = 3000`.
- `packages/party_host/test/city/stop_reveal_steps_test.dart` (new): 7 tests of the pure functions.
- `packages/party_host/test/city/city_stop_mount_test.dart`: pinned hold 3 s becomes 3900 ms (see values below).
- `packages/party_host/test/systest/city_night_frame_test.dart`: pinned 3 s hold becomes the per-stop value from `revealHoldFor` with the 3 s floor.
- `packages/party_host/test/city/city_stop_no_stop_test.dart`: not changed (it pins no hold).
- `packages/party_host/test/systest/city_night_frame_test.dart` also gains `dart:math` and the `stop_reveal_steps.dart` import.

Decisions:
1. `before` is captured at the start of `run()`, not "before commitStop" as the brief says. `StopController._finish` applies the builds to the night before `controller.result` completes, so a snapshot taken just before `commitStop` would already show the built tiles and the reveal would have no steps.
2. The hold floor is 3000 ms. A stop with no tiles gives 400 + 2000 = 2400 ms from `revealHoldFor`, so the floor sets it to 3000 ms, as the brief asks.
3. `revealCapMs` caps the hold only. The brief's "steps speed up evenly if over" is not implemented here; step timing is the view's job (a later slice).
4. A step's counts come from `StopReveal.builds` (a road-crew build counts 1); the road is the builder's token road in `before.tokens`.

Self-check (review-rules part A):
1. Host setups: the TV host path runs the stop through `city_stop_mount_test` (host harness). Phone hosts show no change (no view code touched). Peer-version: no wire change.
2. Kept state: `before`/`after` start with the reveal and are null while the stop is open; `city_stop_mount_test` "shows the reveal and goes idle" still passes.
3. Combinations: pause, host away, "Get ready", dropped link, results and leaving are unchanged; the existing pause test in `city_stop_mount_test` passes.
4. Only files in `allow:` changed.
5. No stop needed.
6. No look changed; N/A.

Tests run: `tools/mine.sh` — format (5 files), analyze (party_host), touched tests: 64 OK, 0 failed. Two fixture errors in my first draft of `stop_reveal_steps_test.dart` (a tied rival at 0 that the spec rule passes) were fixed in the test, not in the code.

Values computed for expectations:
- One build by p1 passing p2 tied at 0: 400 + 1×600 + 1×900 + 2000 = 3900 ms (`city_stop_mount_test`, and the "passing" case in `stop_reveal_steps_test`).
- One build by p1 with p2 and p3 level at 1: 400 + 600 + 2000 = 3000 ms.
- No builds: 400 + 2000 = 2400 ms from `revealHoldFor`, floor 3000 ms.
- 40 builds by p1 (first passes p2 at 0): 400 + 40×600 + 900 + 2000 = 27300 ms, capped to 20000 ms.
- Round-robin of p1 2 builds, p2 1 build: steps p1, p2, p1; passed ids p2, p3, p2; r1 frames 1, 1, 2; r2 frames 0, 1, 1.
- `city_night_frame_test`: each stop's expected hold is derived by calling `revealHoldFor` on that stop's steps (many stops, too many to hand-compute); the floor is asserted through `max`.

## Hand-over

- Ready for the wiring slice: `CityStopState.before`/`after` plus `revealSteps` give the map what it needs; the overtake pill and the step timing are not yet drawn.
- The step-speed-up above 20 s is not implemented (see decision 3).
- Nothing in the brief is left open except the questions below.

## Questions

1. Spec-literal overtake: the first tile of a player on 0 passes any rival also on 0 (a tie before the tile counts as an overtake). Is that intended, or should a pass need the rival to have at least one tile?
2. `before` captured at the start of `run()` rather than before `commitStop` (decision 1). The brief should say so if this stands.
3. Who scales the steps when the reveal would exceed 20 s: the view (planned) or `revealHoldFor`?

## Commit message — a draft

flow4b s1: pure stop reveal steps and the board before the stop

Adds revealSteps and revealHoldFor in city/stop_reveal_steps.dart: one built tile per step,
round-robin by seat, the last frame is the board after the stop, and an overtake names the
rival whose lead it takes. CityStopState carries the boards before and after the stop.
The reveal hold now follows the steps (3 s floor, 20 s cap) instead of a fixed 3 s.
The board before is taken before the picks are built, since the builds land as the round closes.
Pinned hold times in the mount and frame tests are updated; new tests cover order, overtake, tie, cap.

## Status row

flow4b S1 done: pure reveal steps, overtake naming, hold from the steps (3 s floor, 20 s cap), CityStopState before/after; 64 tests OK. Open: the TV view wiring and overtake pill; step scaling above 20 s; the overtake-from-0 rule (question 1).

## Delete

- none
