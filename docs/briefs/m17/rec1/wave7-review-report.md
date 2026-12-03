# Wave7 review (f5): run-wire-record-test.sh case 2

## Summary

- Verdict: small fixes
- Counts: must 0, should 1, could 1
- Checked: the change at `tools/tests/run-wire-record-test.sh:53-56` (diff `6ad522ae..42521f66`): the new assertion uses `$repo`, which is set in `run-wire-lib.sh:174`; no line over 120 columns; file is 119 lines; the stub commits `job: <name>` (`run-wire-lib.sh:133`), so the grep matches the job commit.
- Mark `REVIEW.md:19` is `fixed (f5)` and nothing else on that line changed.
- Top finding 1: REVIEW.md:19 still says the fix is "assert origin has no `batch records` commit", which is no longer what case 2 checks.
- Top finding 2: the f5 report omits the run time the brief asked for.
- Only two findings; no must.

## Findings

- **should** docs/briefs/m17/rec1/REVIEW.md:19 The fix text says "in case 2 also assert origin has no `batch records` commit", but `tools/tests/run-wire-record-test.sh:55` now asserts origin's tip equals the newest `job: ` commit → reword the fix text to "in case 2 also assert origin's tip is the job commit" (Claude to edit; the job was limited to the mark).
- **could** docs/briefs/m17/rec1/f5-report.md:9 The brief asked for the run's seconds next to the RESULT line; the report says "I did not time the run" → time the run once and add the figure, or leave the gap listed under open items (it already is).

## Decisions to confirm

- `tools/tests/run-wire-record-test.sh:55` ties origin's tip to the job commit exactly: any runner commit pushed after the job commit (an extras commit, say) would fail case 2. This follows owner Q46, but a later change that pushes another commit will break this test.
- The comment moved from the brief's `:52` to `:53` (the brief's line was the `run_jobs` call); the report says so. Harmless.

## Could not check

- Whether case 2 fails on the old runner (07bee01e) with the new line 55: not run here, by the brief's rule; the driver runs it. The old-runner behaviour (pushes its record commit after the job commit) is taken from the brief, not read from old code.
- The 7/7 PASS and the RESULT line: the report quotes them; I did not re-run the test (read-only job).
- The report's `tools/mine.sh` result (0 files, 0 packages): not re-run; the brief's check was format only.
- `not read: docs/briefs/m17/rec1/run-findings.md` was read; it holds only refusal lines, and none concerns this job's test.
