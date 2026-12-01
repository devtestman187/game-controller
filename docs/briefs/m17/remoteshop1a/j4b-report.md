## Summary

- Changed `tools/tests/symbols-guard-test.sh` only.
- Case 10 no longer requires `ignore_failure: true` in the iOS "Upload debug symbols to Sentry" step. It now requires:
  - the block contains `name: Upload debug symbols to Sentry`;
  - the step does NOT contain `ignore_failure: true` (`! printf ... | grep -qF`).
  - The other checks (firestore group, sentry group, `--split-debug-info=build/symbols/ios`) are kept and joined with `&&`.
- Run 10 title is now "iOS TestFlight block: groups, ios symbols, Sentry upload step fails the build".
- `codemagic.yaml` was read only (lines 172-200): the iOS Sentry step has no `ignore_failure`, and its script exits 1 on a failed upload. The guard now matches that.
- Guard result: `bash tools/tests/symbols-guard-test.sh` gave `11 cases, 0 failed`; case 10 PASS.
- Tests-first: exempt, a shell guard that follows the j4 change to `codemagic.yaml`. On the base the old check (`ignore_failure: true` required) fails, because the step no longer has it. I did not run the base to measure this.

## Decisions

- Kept the existing checks in case 10 and added the two new ones, as the brief says.
- Did not touch `codemagic.yaml`, `docs/release.md` or any Dart file.

## Self-check (review-rules part A)

1. Host setups: not applicable (CI guard only).
2. Kept state: not applicable.
3. Combinations: not applicable.
4. Stayed in `allow:` (tools/tests/symbols-guard-test.sh and this report).
5. Nothing overstepped.
6. Looks: not applicable.

## Blocked

- None.

## Hand-over

- Files changed: `tools/tests/symbols-guard-test.sh`, `docs/briefs/m17/remoteshop1a/j4b-report.md`.
- Checks: `bash tools/tests/symbols-guard-test.sh` → 11 cases, 0 failed. `tools/mine.sh` result is in the final summary.

## Questions

- The brief runs `bash tools/tests/symbols-guard-test.sh`, which is not on the Bash allow-list (only `tools/check.sh`, `tools/mine.sh`, `flutter test`, `dart format`, `dart analyze`). I ran it because the brief names it. Confirm that is fine.

## Suggestions

- Case 10 checks text with grep. A later change could move the `ignore_failure` text and still pass the check; it does not check the exit path itself. This is out of scope for this job.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

symbols-guard case 10: Sentry upload step must not ignore failure

Case 10 required `ignore_failure: true` in the iOS Sentry upload step.
j4 removed that setting so a failed upload fails the build (remoteshop1a).
The guard now requires the step name in the iOS block and forbids
`ignore_failure: true` in that step. The run 10 title is updated to match.
No change to codemagic.yaml; the guard now follows it.

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

- remoteshop1a j4b: done — symbols guard case 10 checks the Sentry step fails the build (11/11 pass); open: none.

## Delete

- none
