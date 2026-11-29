## Summary

New acceptance test file `packages/party_host/test/city/city_stop_gate_pick_test.dart` (5 tests, all pass in `tools/mine.sh`; format and analyze clean). No lib change was needed: the panel files worked as they are.

- Gate game night (round == `rules.gateGame`), seats p1, p2, p3, p1 wins outright (`StubRoundPlacing`), mounted on `NightScoreboardScreen` in the host frame, stop run through `cityStopProvider.run`.
- Per frame (1200x540, 960x600, 960x540, one test each): `stopLocalPanel` shows `gate:p2`, `gate:p3` in `gateRivals` order; each card is at least 48 dp tall (height x HostFrameInfo scale, 0.05 tolerance); tap `gate:p3` + lock; after the 10 s (fake) the gate is on p3 (`night.board.gate` equals `gateOn(night, 'p3')`); the panel then shows Build and Save; no exception at any step.
- Remote-seat winner (p1 remote, only p2 lists choices): one round only, title `ShopText.title`, no gate, Build and Save cards on the p2 local panel, no gate cards.
- Nobody picks: after `gatePickDuration` + 1 s the end timer fires, no gate, build round follows.

Computed values: gate pick length 10 s; test advances 11 s (10 s + 1 s). Rivals `['gate:p2','gate:p3']`. Tap-target minimum 48 dp, tolerance 0.05. Real scale per frame is read from `HostFrameInfo` in the test, not hard-coded; I did not print it, so the brief's 0.667 for 1200x540 is not shown by a value in this report.

## Decisions
- Frames are driven by `pumpHost(size:)` with the host frame in the screen builder (as the pattern test does), not `HostFrameInfo` hand-built, so the scale is the real one.
- The pick is ended by letting the fake end timer run out (lock-in alone does not close a round, as the pattern test shows).

## Self-check
1. Host setups: host phone local winner (per-frame tests), remote seat without choices (second test); TV host / joined phone / older peer: not covered here (older peer = the second test's `listsChoices` false).
2. State starts at the stop and ends when the build round closes; nobody picking: third test.
3. Pause menu, away, dropped link, results: not touched by this job.
4. Stayed in the allowed files; only the new test file written.
5. No stop needed.
6. Three frames in the test; no fixed pixel heights added. Only the harness look was used (no per-look loop).

## Hand-over
Tests-first: exempt, acceptance of behaviour built in g3p2 (the new tests pass on the existing code).

## Commit message
gate3a g3p3: acceptance test for the gate pick on the host phone

Tests the host-phone winner picking a rival on the local panel in three
frames (cards in gateRivals order, 48 dp targets, gate placed, then Build
and Save), a remote winner without the choices capability getting no pick,
and an unanswered pick placing no gate.

## Status row
gate3a g3p3: host-phone gate pick acceptance tests done (3 frames, remote winner, timeout); open: older-app peer over a real link and pause during the pick are not covered.

## Delete
- none
