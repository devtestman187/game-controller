## Summary

Job f2: review fixes for the j3 tests (hold on the all-locked stop). Test files only; no lib change.

Changed:
- `packages/party_host/test/systest/stop_lock_hold_wire_test.dart`: new control arm `control: the same locked seats with no unlock close by themselves after lockInHold`, placed before the unlock-cancels test (a separate test, not a second arm in the same body). It locks all seats over the wire, elapses `lockInHold + 1 s` (3 s), and expects the stop closed. Without the hold the stop runs to 30 s, so this fails on the old code. The existing unlock test is unchanged.
- `packages/party_host/test/city/stop_lock_hold_test.dart`:
  - (a) cancel test: the `hasScheduledFrame` assertion is replaced by a count of `changes` taken right after `cancel()` and compared after advancing 2 × `lockInHold`. A timer left running by cancel would add a change.
  - (b) deleted the `rig.clock.ms` arithmetic expect in the default-applied test.
  - (c) the default-applied test title was longer than 120 columns; it is now wrapped the way `dart format` wraps it (title text unchanged). The other long title (the grace-deadline one at old line 156) was already wrapped by format. The long line at old 231 was deleted under (b).
  - (d) new case `an unlock during a pause that holds a locked round is seen at the resume: no close at 2 s`.
  - (e) removed `_Rig.server` and its constructor argument; `_rig` still uses the local `server` for teardown.

Test counts seen: `tools/mine.sh` reported `OK 16 tests packages/party_host` (12 in the unit file: 11 original + 1 new; 4 in the wire file: 3 original + 1 control). The analyzer found nothing on the package.

Computed values for the new cases:
- Unit (d): `_lock` at clock 1000 ms; advance 1000 → 2000 ms; pause; unlock `b`; advance 5000 while paused → 7000 ms; resume; advance 2000 → 9000 ms. That is 8000 ms after the all-locked moment, well past the 2 s hold, so a stale hold would have closed the stop. Expect `isRunning` true.
- Wire control: lock at T, elapse 2 s + 1 s slack = 3 s, expect closed.
- Unit cancel test: the change count after cancel is read after one pump and compared after 2 × `lockInHold` (4 s). I did not print the count; the assertion is equality.

Part A self-check (test-only job; items that don't apply are marked so):
1. Host setups: not applicable to a test-only change; the wire control runs on the TV host rig (`stop_lock_hold_wire_test.dart` control arm).
2. Kept state: the hold is kept from the all-locked moment; the control arm shows it ends by itself (control arm test).
3. Combinations: the pause combination is the new case (d) in `stop_lock_hold_test.dart`; the existing pause test is at line ~121.
4. Folder: only the two allowed test files plus this report.
5. Stopped on nothing.
6. Looks: not applicable; no UI changed.

## Hand-over

Not done from the review list (outside this brief's `do:` items, so left as is):
- The six unit tests that pass without the hold (grace/deadline, host undo, late change, gate, close-once, default applied) are not given control arms. They stay as they were; they are regression guards for their own rules. Name them as guards in the j3 report, or assign a job.
- j3-report.md (the part A self-check and the Summary block) is outside this job's allow list.
- stop_controller.dart is 363 lines; the hold split is a lib change and is out of scope here.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

test(party_host): control arm and stronger cancel check for the stop hold

Add a wire control arm: all seats locked with no unlock must close the stop
about lockInHold later, so the unlock test cannot pass without the hold.
Unit cancel test now checks the change count after advancing past the hold,
not the frame schedule. Add a case: unlock during a pause, resume, no close.
Drop the clock-arithmetic expect and the unused _Rig.server field.

Co-Authored-By: Claude Haiku 5.5 <noreply@anthropic.com>

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

remoteshop1a f2: done — hold tests gained the wire control arm, the cancel change-count check and the pause-unlock case. Open: six unit tests remain regression guards (no control arm); j3-report part A and the hold split are not in this job.

## Delete

- none

## Questions

1. The six unit tests without a hold control arm: name them regression guards in the j3 report, or should a later job add control arms?
2. The wire control arm is a separate test, not a second arm inside the unlock test body. Keep it separate?
3. Are the j3 report fixes (part A, Summary block, the "which closes first" sentence) for a job whose allow list includes docs/briefs/m17/remoteshop1a/j3-report.md?
