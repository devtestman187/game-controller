# k5 report: brief-check WARN dirty-target

## Summary

- Added the `dirty-target` WARN: a job whose `allow:` names a path that a job of an earlier wave also allows gets a WARN unless its `dirty:` line names that path. A WARN only; the batch still passes.
- Tests first: two fixtures and two cases were added, and the red run failed on the new case. Then the rule was written and the harness went green (14/14).
- Files: 5 changed (see below). No Dart file changed, so `dart analyze` had nothing to check.
- Decisions:
  - `dirty_check` went into `tools/brief-check-imports.sh`, because that file was under 80 lines (51 before, 69 after). The brief's size rule allowed this, so no new file.
  - The job's own `report:` path is skipped, so a report file never counts as a clash.
  - Matching is exact string equality against the other job's `allow:` entries.
  - `dirty:` items are split on ` · `, as `allow:` is.

## Checks

- Red run (before the rule), `bash tools/tests/brief-check-test.sh`:
  `FAIL a job allowing a file an earlier wave allows, with no dirty: line, is a dirty-target WARN`
  with the tool's output `RESULT: ok: 2 job(s), 0 WARN`. The other 13 cases passed.
- Green run, `bash tools/tests/brief-check-test.sh`: `RESULT: ok: 14 case(s) passed`, run before and after the header comment edits.
- `bash tools/tests/brief-check-workers-test.sh`: every case PASS, no FAIL line. It also prints a corpus listing of real briefs (HIT lines); those are its normal output, not failures.
- `tools/mine.sh`: `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested`, run before and after the header edits.
- `dart analyze`: not run, no Dart file changed.

## Files changed

- `tools/tests/fixtures/brief-check/dirty-missing/batch/waves.txt`, `w1.md`, `w2.md`: new fixture; waves w1 then w2, both allow `lib/a.dart`, no `dirty:` line.
- `tools/tests/fixtures/brief-check/dirty-named/batch/waves.txt`, `w1.md`, `w2.md`: new fixture; as above, and w2 has `dirty: lib/a.dart`.
- `tools/tests/brief-check-test.sh` (157 lines): cases 11 and 12 added, and the header comment now names them.
- `tools/brief-check-imports.sh` (69 lines): `dirty_check <job> <wave>` added, and the header comment now names the `dirty-target` WARN.
- `tools/brief-check.sh` (318 lines): one guarded call line `dirty_check "$j" "${job_wave[$i]}"` in the job loop, after `imports_check`.

## Self-check (review-rules part A)

1. Host setups: not applicable, tooling only.
2. Kept state: none; the rule reads briefs and the per-job tmp files only. Test: case 11 and case 12.
3. Combinations: not applicable.
4. Stayed inside `allow:`: yes.
5. Stops: none needed.
6. Looks: not applicable.

## Questions

1. Folder overlap across waves is not checked: `lib/` in w1 and `lib/a.dart` in w2 do not match as strings, so no WARN. Should the cross-wave check also match a folder against a file inside it, as the same-wave `wave` rule does?
2. The brief's `dirty:` line in k5.md lists the three files this job edits. Those paths are not in any earlier wave's allow in this batch, so the rule is not triggered for them here. I did not run the rule on the real kit1 batch; that is for the owner to see.
3. `tools/brief-check-imports.sh` now holds two rules. If the owner wants one responsibility per file, the `dirty_check` function can move into `tools/brief-check-dirty.sh` with a one-line source change.

## Commit message

k5 brief-check: WARN dirty-target for shared allow paths

Add a dirty-target WARN: a job whose allow: names a path that a job of an earlier
wave also allows gets a WARN unless its dirty: line names that path. The batch still
passes. The check lives in brief-check-imports.sh (under 80 lines) and is called from
the job loop in brief-check.sh. Tests: two fixtures (dirty-missing, dirty-named) and
cases 11 and 12; the red run failed on the missing-dirty case before the rule existed.

## Status row

k5 done: brief-check WARNs dirty-target when a job's allow: shares a path with an earlier wave's job and its dirty: line does not name it (14/14 harness cases, workers harness green). Open: cross-wave folder-vs-file overlap is not checked (question 1); the rule has not been run on the real kit1 batch.

## Hand-over

Nothing is staged or committed. The working tree holds the five files listed above.

## Delete

- none
