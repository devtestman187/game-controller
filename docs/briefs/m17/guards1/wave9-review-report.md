# wave9 review: g2d1 and g2d2 (read-only)

## Summary

Verdict: small fixes
Counts: must 0 · should 3 · could 10
1. docs/briefs/m17/guards1 REFUSALS.md keeps old STOP rows across reruns; verify-batch.sh:144 then fails a rerun that passed (tools/run-refusals.sh:63).
2. tools/run-wave.sh:20 turns the whole guard off silently when run-refusals.sh is missing; the driver-kit says no switch does.
3. docs/briefs/m17/guards1/g2d2-report.md:14 quotes split-test sizes (runner 376, wave 228) that the committed tree no longer has (380, 234).

## Findings

- **should** tools/run-refusals.sh:63 `refusals_start` clears only refusal-stops.txt, so REFUSALS.md keeps earlier runs' rows; a job that stopped once and passed on a rerun keeps its STOP row, and tools/verify-batch.sh:144-150 then fails it for "no owner: line" → make verify-batch.sh:144 read only the last row per job, or start a fresh table in refusals_start.
- **should** tools/run-wave.sh:20 `if [ -n "${dir:-}" ] && [ -f "$dir/run-refusals.sh" ]` skips the guard with no note, and run-jobs.sh:261, :285, :362 and run-review.sh:83, :134 are `declare -F`-guarded, so a missing file disables everything silently → source it unconditionally with `|| exit 2` (as tools/run-jobs.sh:93 does for run-wave.sh) and let the fixture copy it.
- **should** docs/briefs/m17/guards1/g2d2-report.md:14 `runner 376 <= 380, wave 228` is the size line of a tree before g2d1's wiring; wc -l now gives run-jobs.sh 380 and run-wave.sh 234 → rerun tools/tests/run-jobs-split-test.sh on ddb21a61 and quote its sizes line.
- **could** tools/run-wave.sh:18 is 127 columns (and :19 about 121), copied from the evidence hunk → reflow both to 120 columns.
- **could** tools/run-jobs.sh:261, :285 and :362, and tools/run-review.sh:83, are wave9 lines over 120 columns → reflow.
- **could** tools/tests/run-wave-refusals-test.sh:14, :31, :47, :49, :62 and :79 are over 120 columns in the new file → reflow.
- **could** tools/tests/run-wave-refusals-test.sh:9 says the fixture is "that of run-wave-test.sh"; it is tools/tests/run-wave-lib.sh (its fixture() at :130) → name the lib.
- **could** tools/tests/run-wave-refusals-test.sh:13 "each case sets its own below" is not so: fixture() sets the knobs (tools/tests/run-wave-lib.sh:135-137) → say that.
- **could** tools/run-wave.sh:15-17 lists the runner globals the file reads, but not `dir` (read at :20) → add it.
- **could** docs/briefs/m17/guards1/g2d1-report.md:7 "`tools/mine.sh` runs clean" overstates: mine.sh checked 0 files (its own line 37 says so) → say the shell change had no automatic check.
- **could** docs/briefs/m17/guards1/g2d1-report.md:78 the commit draft has no Co-Authored-By line, which the g2d2 draft has → add it if the attribution rule applies.
- **could** docs/briefs/m17/guards1/g2d1-report.md:71 Q1 asks about a 90 s timeout; tools/tests/run-wave-lib.sh:145 uses 30 s and the new test sets none → drop or reword the question.
- **could** tools/run-refusals.sh:71 `${t:0:600}` is a bare magic number (from an earlier job, outside this diff) → a named constant with its unit.
- **could** docs/driver-kit.md:61 does not say that tools/verify-batch.sh:142-149 fails every UNKNOWN row, nor that a review's UNKNOWN (not only its STOP) ends the run (tools/run-refusals.sh:38, :58-59, :82) → say both.

## Decisions to confirm

- tools/run-wave.sh:20 the optional source: a missing run-refusals.sh turns the guard off silently. It came from the evidence hunk and is in neither report's departure list; the only record is the comment at run-wave.sh:19.
- tools/run-jobs.sh:285 `|| true` on the preflight scan: a preflight UNKNOWN is a note only (run-refusals.sh:37-38, verify-batch.sh:142). It matches the hunk's comment; confirm it is meant.
- A review's UNKNOWN ends the run STOPPED (run-refusals.sh:38, :58-59, :82). The driver-kit mentions only a review's STOP.
- The 120-column lines kept as copied: the briefs say copy the hunk, the guidelines say 120 columns.
- Hunk copies checked: the wiring of g2d1 (run-jobs.sh, run-wave.sh) and g2d2 (run-review.sh, driver-kit.md) matches g2-try3.diff:5-12, :17-57, :62-77 and :82-107 line for line; the departures listed in both reports are the only ones I could find there.

## Could not check

- No test was run (review by reading only). The red run (4 of 4 FAIL, g2d1-report.md:13-21), the green run (:28-32) and the 23-case run-refusals-test (g2d2-report.md:15) rest on the reports; run.log has no record of them.
- The new test's text was checked against the brief only: evidence g2-try3.diff:195-253 was not read.
- The reset of REFUSALS.md assumes a rerun reuses the same batch folder; not traced through run-jobs.sh.
- The review log names (run-review.sh:83, :134 against run-review.sh:69, :115) match; the worktree rule in run-refusals.sh:13-14 against tools/flash.sh was not read.
- The interaction with the PAUSED stop (run-jobs.sh:223) and with a refusal STOP was not traced.
- The function lengths of finished_job (run-wave.sh) and final_review were not measured; the hunks add no new function.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

```
guards1 wave9 review: findings on g2d1 and g2d2

Read-only review of the wave 9 jobs g2d1 (runner wiring, cases 1-4) and g2d2
(run-review hook, driver-kit bullet) against their briefs, the guidelines and the
review rules. Only the report file is added; no code is changed.
Verdict: small fixes; 0 must, 3 should, 10 could.
Should: REFUSALS.md keeps old STOP rows across reruns; run-refusals.sh is sourced
optionally, so a missing file turns the guard off silently; the g2d2 size claim is
from a tree before g2d1's wiring.
```

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

- guards1 wave9 review: done — g2d1 and g2d2 reviewed by reading (0 must, 3 should, 10 could, report wave9-review-report.md); open: Claude decides the three should items (REFUSALS.md reset, optional source of run-refusals.sh, g2d2 size claim) and the 120-column lines; no test re-run.

## Delete

- none
