# flow4b f9 report: the overtake pill clears after the last step

## Summary

- Changed the pill so it stays off once the last step's hold is over. The map still shows the last frame, and the timing is unchanged.
- Added one test, run in both looks (menu and TV), in the existing test file the brief names.
- `tools/mine.sh`: format, analyze and the touched tests all passed (11 tests, party_host).

## Files changed

- `packages/party_host/lib/src/ui/stop_reveal_map.dart`: added `bool _ended` (documented). `_advance` sets it with `setState` just before `onDone` on the last step. The pill condition gained `&& !_ended`.
- `packages/party_host/test/city/stop_reveal_map_test.dart`: added the test "the pill is gone once the reveal is over, though the last step passes someone, in both looks". It checks, per look: the pill shows at the start of the last step; after one more hold `done == 1`; `stopOvertake` finds nothing; and the map draws `_steps.last.frame`.

## Self-check (review-rules part A)

1. Host setups: the change is inside `StopRevealMap`, which every host setup uses. The test covers it through the shared harness, which is one host setup. Not separately tested per setup.
2. Kept state: `_ended` starts `false` and turns `true` only at the end of the reveal. With no steps, `_advance` is never called and `_ended` stays `false`; the empty-steps test still passes.
3. Combinations: the pill is also hidden by the existing `step != null` check. `_ended` only hides the pill; the timer and `onDone` are unchanged. Dispose cancels the timer as before. Not tested against the pause menu, host away, dropped link or results screen; the widget does not handle those.
4. Files: only the two allowed files, plus this report.
5. Nothing overstepped.
6. Looks: the new test runs under `forEachLook` (menu and TV). No fixed pixel sizes were added.

## Test values computed (from the test's own timing)

- `revealStartMs`, then step 0 (overtake): holds `revealStepMs + revealOvertakeExtraMs`.
- Step 1 (no pass): holds `revealStepMs`.
- Step 2 (last, an overtake): holds `revealStepMs + revealOvertakeExtraMs`.
- The last step starts at `revealStartMs + 2 * revealStepMs + revealOvertakeExtraMs`. The test checks the pill here.
- `onDone` fires at `revealStartMs + 3 * revealStepMs + 2 * revealOvertakeExtraMs`, one more hold later. This matches the existing `onDone` test, which expects 0 calls one step earlier and 1 call at this point.

## Not verified

- I did not run the new test against the old code and see it fail. The rule asks for this, and I did not run raw `flutter test` because the task forbids it. Reasoning from the old code: `onDone` fires, the index stays on the last step, the last step has a `passedId`, so the pill is still shown and `findsNothing` fails. The runner's revert check should confirm this.
- `mine.sh` formatted two files; I did not inspect the formatted test signature.

## Decisions

- The brief says "new tests go in a NEW file" (G9) but also names `stop_reveal_map_test.dart` in `do:` and `allow:`. I followed the brief and added the test to the existing file. See question 1.

## Questions

1. G9 says new tests go in a new file. Should this test move to a new file? That would need a change to `allow:` and the new file is not in this job's list.
2. Did `mine.sh`'s churn revert run and confirm the test fails on the old code? I could not confirm it from the output I saw.

## Commit message — a draft

Clear the overtake pill after the last reveal step

The reveal kept the overtake pill on screen after its last step's
hold had passed, because the pill only checked the current step.
Set a flag just before onDone on the last hold and hide the pill
while it is set. The map keeps its last frame and the timing is
unchanged. A test in both looks covers the pill after the reveal.

## Status row

f9 done: the overtake pill clears once the last reveal hold is over, with a test in both looks. Open: confirm the new test fails on the old code (mine.sh revert); decide whether the test moves to a new file (G9).

## Delete

- none
