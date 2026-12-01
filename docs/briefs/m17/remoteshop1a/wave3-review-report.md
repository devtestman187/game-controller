## Summary

Verdict: small fixes
Counts: must 3, should 7, could 2
- No defect found in the stop_controller.dart hold paths (pause, resume, cancel, _finish, gate pick).
- Six of the eleven new unit tests pass on the code before this job, so they do not show the hold (stop_lock_hold_test.dart:156).
- The wire unlock test passes without the hold too (stop_lock_hold_wire_test.dart:62).
- j3-report.md has no review-rules part A self-check (j3-report.md:21).

## Findings

- **must** packages/party_host/test/city/stop_lock_hold_test.dart:156 Six unit tests (lines 156, 170, 183, 197, 234, 245) pass without any hold, since the stop then stays open to its deadline, so they cannot show the hold works → give each a control arm (all seats lock and the stop closes about 2 s later, which fails on the old code), or name them regression guards in the report.
- **must** packages/party_host/test/systest/stop_lock_hold_wire_test.dart:62 Without the hold the stop is still open 3 s after the tap, so the test passes on the old code and cannot show the unlock cancelled anything → add a control arm without the tap that must close by itself after `lockInHold`.
- **must** docs/briefs/m17/remoteshop1a/j3-report.md:21 The report has no part A self-check (host setups, kept state, combinations, folder, stop, looks), which the review checklist item 7 requires → add the six one-line answers, each with its test (A3 pause: stop_lock_hold_test.dart:121).
- **should** packages/party_host/test/city/stop_lock_hold_test.dart:245 The cancel test checks `tester.binding.hasScheduledFrame`, which says nothing about the hold timer, so a timer left running by cancel would close a stopped round unseen → assert on what the timer would change (the round's closed state or its change count) after the advance.
- **should** packages/party_host/test/city/stop_lock_hold_test.dart:231 The last expect checks the test's own clock arithmetic (1000 + grace + hold + 2), which tests the fake clock rather than the close → delete it; the `isRunning` and `byDefault` checks above already prove the close.
- **should** packages/party_host/test/city/stop_lock_hold_test.dart:220 This testWidgets title line runs past 120 columns, and so does line 231; the j3 report says `dart format` ran, so these were not wrapped → wrap both as dart format does.
- **should** packages/party_host/test/city/stop_lock_hold_test.dart:139 No test covers an unlock (or a drop) during a pause that holds a locked round, though `_syncHold` runs while paused → add a case: lock all, pause, unlock one seat, resume, and expect no close at 2 s.
- **should** packages/party_host/lib/src/city/stop_controller.dart:287 The file is now 363 lines, past the ~300 guideline, and the hold is a separate responsibility; the job's allow list gave no file to split into → move the hold (its fields, `_syncHold`, `_startHold`, `_onHoldEnd`, `_stopHold`) to its own file in a later job.
- **should** docs/briefs/m17/remoteshop1a/j3-report.md:3 The tests-first claim says the new files "failed to compile (no lockInHold)", which is not a failure of behaviour, and no unit case is reported failing on the old behaviour (only the wire mutation is) → say which unit cases failed on an assertion before the lib change, or that none did.
- **should** docs/briefs/m17/remoteshop1a/run-findings.md:2 The runner records that j3's report has no Summary block in its first 40 lines → add a Summary block at the top of j3-report.md.
- **could** docs/briefs/m17/remoteshop1a/j3-report.md:12 The deadline paragraph ends "either way once" and does not say which closes first → state that a lock at 28.5 s is closed by the 30 s deadline, the hold being due at 30.5 s.
- **could** packages/party_host/test/city/stop_lock_hold_test.dart:30 `_Rig.server` is set and never read → remove the field and its constructor argument.

## Decisions to confirm

- packages/party_host/lib/src/city/stop_controller.dart:280: a locked seat that re-picks another card (still locked) restarts the 2 s instead of cancelling it; the same in effect, but confirm against the SPEC wording "changes its pick cancels".
- packages/party_host/test/systest/stop_lock_hold_wire_test.dart:62: the brief's case "a seat reconnects unlocked cancels the hold" has no test as written, because a reconnect alone changes no lock (packages/connection/lib/src/choice_round.dart:263-267 emits no change); the test taps unlock after rejoin instead. Confirm that is the intended meaning.
- packages/party_host/lib/src/city/stop_controller.dart:287: a locked seat that goes away keeps its lock, so a drop never cancels or restarts the hold; a seat away in its grace and not locked holds the stop to 30 s, as the brief asks. Confirm.
- packages/party_host/lib/src/city/city_night_restore.dart:5: `_restoreNight` is a top-level function; the reason given ("a part file cannot hold class members") is not accurate, because the brief's extension option works. No defect; confirm the choice.

## Could not check

- No tests, analyze or format were run (read-only job; no checkout of the old code). "Passes on the code before this job" is judged by reading the code paths, not by running them.
- The 120-column findings come from a grep, not from `dart format`.
- The test counts claimed in the reports (113, 313, 58 tests; 11 symbols-guard cases) were not re-run.
- SPEC.md was not read (not in this review's list); the "changes its pick cancels" wording comes from the j3 report.
- The three jobs touched no docs beyond their reports; the docs were not searched for stale "30 s close" wording.
- The 10 s `until` timeout in the wire tests is taken from the j3 report's mutation text, not from the harness.

## Commit message — a draft

review: wave3 (j3, j5a, j4b) findings for remoteshop1a

Review only; no code or test changed. Findings: six unit tests and one wire
test pass without the lock-in hold, so they need control arms; the j3 report
lacks the part A self-check and a Summary block; the cancel test checks a
frame flag, not the timer; two lines pass 120 columns. No defect found in the
stop_controller.dart hold paths.

## Status row

remoteshop1a wave3 review: done (verdict small fixes; 3 must, 7 should, 2 could). Open: test control arms and the j3 report fixes, then the 4 decisions.

## Delete

- none
