## Summary

Verdict: needs Claude (the tests-first exemption and the lock timing are Claude's call; the rest are small fixes).
Counts: must 1 · should 6 · could 2.
1. must: all five tests pass on the code as it was (run.log:34), so the tests-first rule applies unless Claude confirms the brief's exemption.
2. should: the three frames never reach the brief's scales. pumpHost(size:) gives scale 1.0 for all three (host_frame.dart:49, host_harness.dart:83-84), so the 0.667 / 1.333 / 2.0 frames are not tested.
3. should: the tap-target check multiplies a device-px rect by the scale a second time (test:169).

## Findings

- **must** packages/party_host/test/city/city_stop_gate_pick_test.dart:156 All five tests pass on the code as it was (run.log:34 "passes on the old code, exempt by its brief"), so none shows the behaviour is new → Claude confirms the exemption, or each test is shown to fail on the code before the g3p2 commit.
- **should** packages/party_host/test/city/city_stop_gate_pick_test.dart:30 The frames give scale 1.0, not the brief's 0.667 / 1.333 / 2.0, because pumpHost sets the device size (host_harness.dart:83) and HostFrame computes min(w/960, h/540) (host_frame.dart:49) → build HostFrameInfo at the brief's scales as stop_view_test.dart:21-23 does, or assert the scale and report it.
- **should** packages/party_host/test/city/city_stop_gate_pick_test.dart:169 `rect.height * scale` scales a rect that getRect already returns in device px (the FittedBox at host_frame.dart:51), so a 24 px card passes at scale 2.0 → compare `rect.height` with `_minTapDp - _toleranceDp`.
- **should** packages/party_host/test/city/city_stop_gate_pick_test.dart:177 The brief (item 1) says locking places the gate, but the test asserts it is not placed at lock; the code places it at pick end (stop_controller.dart:178-179) → Claude confirms the timing and the report lists it under Decisions.
- **should** packages/party_host/test/city/city_stop_gate_pick_test.dart:156 The tap-target and overflow checks run only in the default look; review rule A6 requires every look, and stop_view_test.dart:15 already imports all_looks.dart → run the frame loop through the all-looks helper.
- **should** packages/party_host/test/city/city_stop_gate_pick_test.dart:47 `_Scheduler.schedule(Duration after, …)` never reads `after` (an unused parameter, guideline §2) → drop the parameter, or record it and assert it equals gatePickDuration in the third test.
- **should** packages/party_host/lib/src/city/stop_controller.dart:188 `pause()` freezes the gate pick, but no test pauses during the pick; review rule A3 asks for the pairs to be named and tested, and the report says "not touched" → add a pause-during-pick test, or list the pair as "not tested" in self-check line 3 (docs/briefs/m17/gate3a/g3p3-report.md:19).
- **could** packages/party_host/test/city/city_stop_gate_pick_test.dart:86 `_mount` is 56 lines (guideline §3: about 40) → split the server and roster setup from the stop start.
- **could** docs/briefs/m17/gate3a/g3p3-report.md:17 Self-check A1 answers "TV host / joined phone" with "not covered" rather than a one-line "not affected", and calls the listsChoices double an "older peer", which is not a build one version older → answer each A1 setup in one line and say the double is a stand-in.

## Decisions to confirm

- The tests-first exemption (g3p3.md:8, run.log:34): an acceptance test of g3p2 behaviour; the review rule says a test that passes on the old code is a must, so Claude decides whether the exemption stands.
- Gate placed at pick end, not at lock (test:177; stop_controller.dart:178-179): differs from the brief's item 1 wording and is not in the report's Decisions.
- Scale of the frames comes from pumpHost(size:) (test:99-101), which gives 1.0 rather than the brief's scales (test:30); the report says the scale is "the real one" without giving its value.
- `_toleranceDp = 0.05` (test:34) lets a card of 47.95 dp pass the 48 dp target; the brief named 48 dp only, and the report does not list the tolerance as a decision.

## Could not check

- Whether the five tests fail on the code before g3p2: no checkout is allowed; run.log:34 says they pass on the old code.
- The analyzer result (the report says analyze is clean): not run, so unused imports in the test file are unverified.
- The scale value per frame (1.0 by reading host_frame.dart:49 and host_harness.dart:83-84): not run, so not printed.
- Whether getRect returns device px through the FittedBox: read from host_frame.dart:51, not run.
- Pause and host-away combinations with the pick beyond what stop_controller.dart shows: not traced.

## Commit message

review of gate3a wave3 (g3p3): findings on the gate pick acceptance test

Review of aefee23a (g3p3) against the coding guidelines, the review rules and its brief.
Report only; no code or test changed.
Findings: the tests pass on the old code (exemption to confirm); the frames run at scale
1.0, not the brief's 0.667 / 1.333 / 2.0; the tap-target check scales a device-px rect
twice; the lock timing differs from the brief; no look loop; no pause-during-pick test.

## Status row

gate3a wave3 review of g3p3: done, verdict needs Claude; open: tests-first exemption, frame scales, tap-target formula, lock timing, all-looks run, pause during pick, unused parameter.

## Delete

- none
