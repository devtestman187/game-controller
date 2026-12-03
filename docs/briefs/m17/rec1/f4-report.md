# f4 report: case 13 compares the removal commit exactly

## Summary

- Files changed: `tools/tests/run-wire-test.sh` (case 13: comment at :140-141, exact compare at :143); `docs/briefs/m17/rec1/REVIEW.md` (line 18 only: `fixed (f3)` to `fixed (f4)`). Nothing else.
- Test-only change, tests-first exempt (test-only, as the brief says). No Dart files: `tools/mine.sh` reported `0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested`, so there was nothing for dart analyze to check.
- Old-code proof not run here (the driver does it on a temp copy).

## Answers to the brief's read items

1. `lock_take` (tools/run-steps.sh:235-249) writes nothing to STOP.md. It reads and writes only `$WORK/lock` (:237 reads, :248 writes; `lock_remove` at :230-233 removes only `$WORK/lock`). Its contact with the stop record is none.
2. Case 13 assertion, tools/tests/run-wire-test.sh:143:
   `[ "$(head -n 1 "$STUB_RECORD_ARGS")" = "$batch/STOP.md" ]; then r=0; else r=1; fi`
   The comment at :140-141 now says the removal is the first record call and names STOP.md alone, and that the stop after it records run.log and STOP.md (save_stop, tools/run-steps.sh:194-199), so a grep for the path would pass without the removal.
3. REFUSALS.md: `save` (tools/run-jobs.sh:174) appends `$B/REFUSALS.md` when that file exists. The removal save (run-steps.sh:211) is the first record call of the run, and clear_last_stop runs first, so the file would have to exist already. The fixture does not create one: `fixture` (tools/tests/run-wire-lib.sh:172-192) copies the template and writes no REFUSALS.md, and neither run-wire-lib.sh nor run-wire-test.sh mentions REFUSALS. If one did ride along, line 1 would read `…/STOP.md …/REFUSALS.md`, so the exact compare would fail (a false fail, never a false pass).
4. `bash tools/tests/run-wire-test.sh`: `RESULT: ok: 12 case(s) passed`, about 65 s (wall clock from `date +%s`: 1796332038 to 1796332103).

## Notes

- The brief cites run-jobs.sh:186-200 for `save`. In this tree `save` is at run-jobs.sh:170-180; :186-200 holds `save_extras`, `pushing` and `report_bad`. The behaviour the brief describes is at :174, so I used that.
- The removal's save only keeps paths whose `git status` changed (run-jobs.sh:175). STOP.md is deleted from the worktree, so it is kept, and the commit's subject is `runner: removal of the last stop's STOP.md` (run-steps.sh:211).

## Self-check (review-rules part A)

1. Host setups: not applicable (a test-only change in the runner's wire test; it touches no host). The wire test's 12 cases ran against the runner as it stands.
2. Kept state: case 13 covers the start that removes the last stop's STOP.md; the no-stop start is covered by the other cases in the same run (all 12 passed).
3. Combination with pause menu, host away and the rest: not applicable (no app code).
4. Folder and allow: changed only the two allowed files; this report is the third.
5. Stopped rather than overstepped: none needed.
6. Looks: not applicable (no UI).

## Checks

- `bash tools/tests/run-wire-test.sh`: PASS, `RESULT: ok: 12 case(s) passed`.
- `tools/mine.sh`: PASS, `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested` (run once after the edits; no fix needed).

## Questions

- wave5-review-report.md:9 and f3-report.md:69-70 still describe case 13 as checking "the removal is the first record call". That text is in f3-report.md, which is outside this job's allow list, so I did not change it. Should the f3 report be corrected in a later job?

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

```
rec1 f4: case 13 compares the removal commit exactly

Case 13 grepped the first record line for the STOP.md path, which the
stop's own save (run.log and STOP.md) also satisfies, so the test passed
without the removal commit. The first line is now compared exactly with
$batch/STOP.md, and the comment says why. REVIEW.md:18 is marked fixed (f4).
Test-only change; no runner code changed.
```

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

rec1 f4 done: case 13 of run-wire-test.sh compares the removal commit exactly and REVIEW.md:18 is marked fixed (f4); the wire test passes 12/12. Open: the old-code proof of case 13 (the driver runs it), and the f3 report's case-13 wording (f3-report.md:69-70).

## Delete

- none
