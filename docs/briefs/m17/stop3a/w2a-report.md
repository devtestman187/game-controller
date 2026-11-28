## Summary

New `StopController` (+ `stopDuration` 30 s, `stopGrace` 8 s) in `packages/party_host/lib/src/city/stop_controller.dart`; 11 tests in `test/city/stop_controller_test.dart`. `tools/mine.sh`: OK, 12 tests in party_host, format and analyze clean.

- Absent seats auto-save at `start()` (night.saveBolts, Bolts +2) and are left out of the round; their reveal is saved true, byDefault true.
- Present seats' cards come from `stopCards` with that player's live Bolts, cap, tilesLeft and gate state.
- At close, in seat order: Build n goes through `night.build`. A Build the player can't afford, or can't lay (cap, tiles left), or a player who became absent, falls back to Save. A Build on a gated tile is an `openedGate` reveal and changes nothing. Everything else is Save.
- `result` completes once with one `StopReveal` per seat. `cancel()` applies nothing and `result` never completes.

Computed values (CityNight of 4 players): tileCost 3, buildCap 3, saveBonus 2. Three saves give 6 Bolts, enough for Build 2. After Build 2: Bolts 0, tilesBuilt 2, token tilePosition 1. `secondsLeft` is 30, then 18 after 12 s on the clock, then 0. After a pause at +4 s and 10 s paused it reads 26, then 25 one second after resume.

### Decisions
- Added optional `roundNumber` (default 1) to the ctor: `ChoiceRoundSetup.round` is required and the phones' picks must name it. The night wiring can pass the real number.
- Added `pause()` and `resume()` to the controller. `ChoiceRound` keeps its end time private and `pause` fires no change event, so the controller needs its own record to move `secondsLeft` by the pause. If the night wiring pauses `ChoiceRound` directly, `secondsLeft` freezes at the first read after the pause and the end time is not moved on resume. w2m should call the controller's `pause`/`resume`.
- The test for "ends at stopDuration" checks the timing the controller hands to `roundFor` (duration = `stopDuration`) and `secondsLeft` on the fake clock. The round's own end timer is a real `Timer`, so the tests close the round by hand and don't wait 30 s.

### Self-check (R part A)
1. TV/PC host, phone on "Play on this phone", "Show on this device", joined phone, older peer: not tested. The controller has no screen and no host setup. Old phones go through `onRound` (w2m). Tested: a host with no phones (grace default) and absent seats.
2. Kept state: starts at `start()`, ends at close or `cancel()`. Nothing happening: no present seat means the stop finishes at once (`_finish`). Not covered by a test.
3. Pause: the pause/resume test. Away phone: the grace test. Cancel: the cancel test. Menu look, "Get ready" and results: w2m/w2e.
4. Stayed inside allow.
5. Nothing stopped.
6. No UI in this job.

## Hand-over
- Nothing in the night flow uses it yet (w2e, w2m).
- No test covers all seats absent.

## Commit message
stop3a: StopController, one build-stop round for everyone

New StopController runs one ChoiceRound for the present players at a
build stop (30 s, grace 8 s, default Save). Absent seats auto-save
at start. At close the picks are applied to CityNight in seat order:
Build n, Save, or an Open gate request (nothing changed). Returns one
StopReveal per seat. Tests added.

## Status row
stop3a w2a: StopController done and tested; open: night wiring, screen, gate opening (w2e, w2m, gate3a).

## Delete
- none
