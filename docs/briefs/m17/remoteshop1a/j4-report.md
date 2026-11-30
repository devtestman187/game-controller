# remoteshop1a j4: stale-round test, iOS Sentry step, release checklist

## Summary

Files changed (all inside `allow:`):
- `packages/party_host/test/systest/remote_stop_pick_test.dart`: one new systest, "a stale pick leaves the offered round pick as it was, unlocked, and a silent phone unpicked". The three existing tests are unchanged.
- `tools/tests/symbols-guard-test.sh`: case 10 now requires the step `name: Upload debug symbols to Sentry` and rejects `ignore_failure: true` in that step. Its run title changed to match.
- `docs/release.md`: the table row loses "(UNPROVEN)"; the failure sentence now says a failed iOS upload fails the build; the open-items bullet became a checklist line.

Test counts seen: `tools/mine.sh` reported `OK 4 tests packages/party_host` (the 3 existing tests plus the new one in the touched file). `dart analyze` on the test file: No issues found.

Existing test (driver finding): the "a pick naming a stale round is ignored by the host" test at :58 already fails under the choice_round.dart:246 mutation (MUTATIONS.md: `Expected: empty Actual: Set:['phone-1']` at line 67). I did not weaken or rewrite it. I did not re-run the mutation: lib files are out of my allow list, so the runner must run it to prove the new test.

Decisions:
- The new test is a second `systestWidgets` case in the existing file, not a new file. It needs the same rig, and the brief names this file. The existing test's sequence ends in `finishStop`, which locks every seat, so a pick made before the stale one could not be seen in the reveal. The new test closes the round directly with `close()` and reads the outcomes.
- The release checklist line uses a `- [ ]` checkbox, to read as a checklist item. The brief's text is otherwise verbatim.
- The release table row keeps "(codemagic.yaml)" and drops only "(UNPROVEN)", as the brief says.

Blocked / not done here:
- The Codemagic patch is NOT applied in my tree. `codemagic.yaml` still has `Upload debug symbols to Sentry (UNPROVEN)` and `ignore_failure: true`, so case 10 FAILS in `bash tools/tests/symbols-guard-test.sh` now. The runner applies `docs/briefs/m17/remoteshop1a/ci-codemagic.patch` (step renamed, `ignore_failure` removed). I reasoned from the patch: its added lines contain no `ignore_failure`, and the new step name matches the guard, so case 10 should pass once applied. This is not run.
- `tools/check.sh` was not run, as the brief says.

## Hand-over

- Runner: apply `ci-codemagic.patch`, then run `bash tools/tests/symbols-guard-test.sh`; expect 11 of 11.
- Runner: run the stale-round mutation (choice_round.dart:246) and confirm `remote_stop_pick_test.dart` fails on the new test as well as on the existing one.
- Owner: the fail-loud iOS upload is unproven until a real iOS TestFlight build shows `upload ok` in the log and the symbols in `thumbparty-phone`.

## Self-check (review-rules part A)

1. Host setups: the test uses the TV/PC host through `CityRig.open` with two remote phones. The local player is a seat but makes no pick in the new test (it is not a phone host). Covered by `rig.seats` and the `[_, p1, p2]` destructuring.
2. Kept state: the unlocked pick is held until `close()`; the test checks it is not locked before and after the stale pick. Nothing is kept after the round closes.
3. Combinations: not applicable beyond the existing stop; no pause or leave is involved in this test.
4. Folder and allow list: 4 files, all in `allow:`.
5. Stop: not triggered.
6. Look: no UI change; no look is touched.

## Commit message — a draft

Stale-round test; iOS Sentry upload fails the build

Add a systest that a stale pick leaves the offered round's pick as it was, unlocked, and that a phone with no pick stays unpicked. The existing stale-round test already fails under the choice_round.dart:246 mutation; this adds the part it did not pin.
Guard case 10 now requires the iOS Sentry step and rejects ignore_failure in it. The step itself comes from ci-codemagic.patch, applied by the runner.
release.md: the iOS upload fails the build; the fail-loud upload is an open checklist item until a real iOS build shows upload ok.
Not verified: the Codemagic run; case 10 fails until the patch is applied.

## Status row

j4 done in code: stale-round systest added (pinned by the mutation run in the runner), guard case 10 and release.md updated. Open: apply ci-codemagic.patch and rerun the guard (11/11); the fail-loud iOS Sentry upload is unproven until a real iOS TestFlight build shows `upload ok`.

## Delete

- none
