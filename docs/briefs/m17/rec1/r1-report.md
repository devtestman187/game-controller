# rec1 r1 report

## Summary

- REPORT.md rewritten from the numbers in r1.md, checked against HANDBACK.md (Stage 9 and earlier sections). The three owner: lines are kept verbatim at the top, in the same order and with no blank line between them.
- Figures copied as given: runner 12 starts (11 restarts), 9 STOPPED lines (3 pauses), 1 HAND-FIX-EVENT, 10 haiku jobs, ladder 1, Sonnet 0; job list with turns/min and results; failure classes; reviews; refusals; full selftest 70/70 at 1ca541f5.
- Wall time 5 h 40 min checked: 10:13:51 to 15:54:31 is 5 h 40 min 40 s.
- Job count checked: c1-c5 and f1-f5 is 10. Review counts checked: wave4 10 = 2 must + 5 should + 3 could (HANDBACK.md "Reviews" and Stage 5 part 2).
- No Dart files in this job, so dart analyze has nothing to check.
- No file other than REPORT.md and r1-report.md was changed. No test was run. No git write was made.

## Decisions

- Kept the owner lines in the exact order given in r1.md, with no blank lines between them, so the `^owner:` grep in verify-batch.sh reads them the same way.
- Put the 5-line improvement analysis under a `## Improvement analysis (proposals only)` heading. The five numbered proposals are the 5 lines; the heading is not counted.
- Wrote the Jobs list as one line per job pair, as in r1.md, and added the sentence "Result 0 for every job except f1 (applied by hand)" to state the result field.
- Did not copy any cost figure (owner rule). The "Costs" line only says costs are not in this file.
- Did not add a Proposed lessons list; the count is 0 as given.

## Self-check (review-rules part A)

- Items 1-6 do not apply to this docs-only job; no host, state, look or lib code was touched. Tests-first: exempt docs.

## Checks

- tools/mine.sh: run once after the change; result in the closing summary.

## Questions

- None for the owner. Note for main: r1.md says "check: format" but the task tells me to run tools/mine.sh only and not tools/check.sh; I followed the task.

## Commit message — a draft

Rewrite rec1 REPORT.md from the batch numbers

Replace the stub REPORT.md with the full rec1 batch report: runner starts,
jobs with turns and minutes, failure classes, reviews, refusals, the
selftest result and the proposed improvements.
The three owner: lines are kept verbatim at the top.
Only docs/briefs/m17/rec1/REPORT.md and r1-report.md change; no tool file.
Co-Authored-By: Claude Haiku 5.5 <noreply@anthropic.com>

## Status row

rec1 r1 DONE: REPORT.md rewritten with the batch figures and the three owner lines; open: the batch-close edits (run.log full-check line, STATUS.md line, STOP.md removal) and the commit of REPORT.md (owner's commit-record step).

## Delete

- none
