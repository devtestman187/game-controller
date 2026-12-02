# k13 report: no pause after a wave whose review found no must

## Summary

- Done: after a non-last wave, `pause_after_wave` now skips the pause only when `wave<n>-review-report.md` exists and its Counts line says `must 0` (or `0 must`). A missing or unreadable report still pauses (owner rule, Q8).
- Test first: new `tools/tests/run-pause-test.sh` (4 cases). Red before the fix: `must-0-no-pause` got 7 want 0; `must-0-other-form-no-pause` got 7 want 0. Green after the fix: all 5 PASS.
- `tools/run-wave.sh` is 249 lines (limit 250): 3 new code lines, the rest are comment edits on existing lines.
- Tests: run-pause-test green; run-stops-test RESULT: ok: 28 case(s) passed; run-jobs-split-test RESULT: ok: 13 case(s) passed (sizes hold: wave 249); run-tune2-test all 6 PASS (the repair: `${B:-.}` default).
- `tools/mine.sh`: RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested (no Dart file changed, so no dart analyze or fmt was needed).
- Not run: tools/check.sh (per the job's instructions; the script runs its format check after I finish).

## Files changed

- `tools/run-wave.sh`: `pause_after_wave` (new: `local must`, the sed of the Counts line from `${B:-.}/wave$1-review-report.md`, and a `[[ ... =~ ... ]] && return 0` skip). Comment-only edits: the turn_cap comment at line 102 now names the rc 1 + Summary acceptance (:120); the wave_wait comment at line 195 now says the guard keys on the cwd repo's HEAD and that a deleting commit turns it off.
- `tools/tests/run-pause-test.sh` (new): sources `pause_after_wave` from run-wave.sh the way run-tune2-test does, sets `RUN_PAUSE_AFTER_WAVE=1` and `WAVES=(a b c)` inside the test, and checks:
  1. report `Counts: must 0, should 4, could 6.` on wave 1 → rc 0 (no pause).
  2. report `Counts: 0 must, 0 should, 3 could.` → rc 0 (no pause).
  3. report `Counts: must 1, should 5, could 4.` → rc 7, and the log names `PAUSED after wave 1`.
  4. no report → rc 7 (pause).
- `docs/briefs/m17/tools6/k13-report.md`: this report.

## Computed values

- Wave count in the test: `#WAVES[@]` = 3, so wave 1 is a non-last wave.
- Regex: `(^|[^0-9])(must 0|0 must)([^0-9]|$)`. It matches `must 0,` and `0 must,`; it does not match `must 10` or `must 1`.
- run-wave.sh: 249 lines (wc from the split test: "wave 249").

## Questions

1. The brief says "the Counts line says must 0". Both real forms occur in the repo (`must 0 · should 4` in newer reports, `0 must, 0 should` in older ones). I accept both. Say if only the `must 0 ·` form should count.
2. The brief asks for "(by design)" at line 195 and for the "fixtures that never had it: as before" clause. I dropped both to fit the comment on one line (the 250-line limit). Tell me if you want them back on an extra line, which would take the file to 250 lines or more.
3. Comment line 102 is longer than 120 columns. The file already has many such lines; I left it that way.

## Suggestions

- The regex and the Counts sed should move into a small named function if other callers need the same rule.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

runner: no pause after a wave whose review found no must

After a non-last wave, pause_after_wave skips the pause when the wave
review report exists and its Counts line says must 0 (or 0 must). A
missing or unreadable report still pauses. tools/tests/run-pause-test.sh
covers both forms, the must 1 pause and the missing report (red before
the change). The guard comments in run-wave.sh now say it keys on the cwd
repo's HEAD, and that a commit deleting run-refusals.sh turns it off.

## Status row

k13 done: no pause after a wave whose review found no must (run-pause-test green, run-wave.sh 249 lines). Open: the Counts line accepts both forms (Q1); the line-195 "by design" wording was dropped for the line limit (Q2); tools/check.sh not run (the script runs it).

## Delete

- none
