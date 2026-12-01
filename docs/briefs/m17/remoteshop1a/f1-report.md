# f1 report: j1 review fixes

## Files changed
- packages/party_host/test/night_start_replace_test.dart: comment fixed (the join screen does draw `hostTitleBarBack`; the round screen does not); new cases: frame arrow at the join screen at round 0 drops the night, pause Quit in round 1 before a record drops it, pause Quit after round 1 is recorded keeps it; helpers `_pumpRoute` (the repeated 500 ms pump pair, constant `_routeStepMs`), `_pressStart`, `_pauseInRound`; imports `src/ui/route_handoff.dart`.
- packages/party_host/lib/party_host.dart: removed the `route_handoff.dart` export.
- packages/party_host/lib/src/ui/route_handoff.dart: explicit `RouteHandoff()` constructor with a dartdoc (no behavior change).

## Checks
- tools/mine.sh: OK, 1511 tests in party_host (run twice after the last fix).
- The new cases are guards that pass on the unchanged lib by design (tests-first exempt).

## Computed values
- `_routeStepMs` = 500 (the previous literal). Start press waits `Pausable.startGrace * 2` (1000 ms) after round start, since Start does nothing for the first 500 ms of a game.

## Notes
- First version of the pause cases flaked under mine's parallel load (Start pressed too near the grace window); the settle past the grace fixed it (three clean runs after).
- No other file used the RouteHandoff/followRoute export.

## Commit message
remoteshop1a f1: more B-032 back-out guards, RouteHandoff not exported

Adds tests for the join screen's frame arrow and the pause menu's Quit
before and after round 1 is recorded. Moves the repeated route pumps into
one helper, fixes a wrong comment, and drops the RouteHandoff export from
party_host.dart (the test imports src/). Adds a dartdoc constructor.

## Status row
f1 done: three more back-out guards, RouteHandoff no longer public; nothing open.

## Delete
- none
