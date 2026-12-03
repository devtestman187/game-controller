# rec1 wave8 review (r1): report

## Summary

- Verdict: small fixes.
- Counts: must 0 · should 2 · could 0.
- Owner lines: the three `owner:` lines in REPORT.md:1-3 match r1.md:9-11 word for word.
- Selftest 70/70 at 1ca541f5 (601 s), run-stops 279 s / 299 s, section figures and the wave4 count (2 must, 5 should, 3 could) match HANDBACK.md.
- Wall time 10:13:51 to 15:54:31 is 5 h 40 min 40 s: correct.
- Diff in range 9398066a..762dc68c: REPORT.md and r1-report.md only.
- Top findings: (1) REPORT.md:43 states batch-close work as done that HANDBACK.md:260 lists as not yet written; (2) r1-report.md:26 claims mine.sh ran and gives no result; (3) none more.

## Findings

- **should** docs/briefs/m17/rec1/REPORT.md:43 "check.sh: added by batch-close" states batch-close work as done, but HANDBACK.md:260 and r1-report.md:45 list the batch-close edits as open; no HANDBACK line records check.sh being added → reword as pending, or cite the commit that added it.
- **should** docs/briefs/m17/rec1/r1-report.md:26 says tools/mine.sh was run once with the result "in the closing summary", so the report itself records no result; r1.md allows only `check: format` and `run no test` → write the mine.sh RESULT line into this report, or say it was not run.

## Decisions to confirm

- The added heading `## Improvement analysis (proposals only)` and the added sentence "Result 0 for every job except f1 (applied by hand)" (REPORT.md:21, :52) are the worker's own additions; they are harmless, but neither was in r1.md.
- r1-report.md:30 and the mine.sh run (r1-report.md:26) go beyond the brief's `check: format` line; the owner should confirm mine.sh is the intended check for a docs-only job.

## Could not check

- not read: docs/briefs/m17/rec1/run.log (not in this folder): runner starts 12, STOPPED lines 9 (3 pauses), HAND-FIX-EVENT 1, first and last log times, and the per-job turns/min figures; HANDBACK.md confirms only c1 13/3, c2 21/5, c3 47 turns, f2 19/7, f3 39/4, the report job's parking and f1's kill.
- Review counts for wave3 (6), wave5 (2), wave6 (2) and wave7 (2): HANDBACK.md gives only "0 must" for wave3, wave6, wave7 and no count for wave5; the counts would be in REVIEW-VERDICTS.md, not read.
- "all haiku" (REPORT.md:12) and "ladder 1, Sonnet 0": only c1 and c2 ladder 1 is confirmed (HANDBACK.md:221).
- Improvement 3 ("caught the c3-c5 and f2 misses late"): not confirmed in HANDBACK.md.
- docs/briefs/m17/rec1/REFUSALS.md (cited at REPORT.md:35): not read.
- not read: docs/coding-guidelines.md as a whole; the worker extract was used. Doc-only job, so no code rule applies to REPORT.md or r1-report.md.
- No `git show` of 762dc68c was run; the file list comes from the `git diff --stat` ranges only.

## Commit message — a draft

none: read-only review; nothing to commit.

## Status row

wave8 review (r1): done, small fixes listed (2 should); open: the REPORT.md:43 wording and the r1-report.md:26 mine.sh result, both for the r1 worker's fix.

## Delete

- none
