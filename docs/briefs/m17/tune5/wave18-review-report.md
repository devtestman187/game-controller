## Summary

Verdict: small fixes (r6, docs only; no code changed).
Counts: must 1, should 3, could 1.
Top three:
1. REPORT.md:230 says the t0b red run was "moved to the tools backlog", but the Tools backlog (REPORT.md:180-193) has no t0b entry.
2. REPORT.md:219 says a hand-fix event line for r4 was "appended late (part 13)" in run.log; run.log has no such line.
3. r6-report.md:20 says "Update (f3)" is the first line of t2a/t2b-report.md; it is line 3.

## Findings

- **must** docs/briefs/m17/tune5/REPORT.md:230 The Downgraded entry says the t0b red run was moved to the tools backlog, but the backlog (REPORT.md:180-193) has no t0b item; `t0b` appears only at :209 and :230 → add a backlog bullet for the red run on the old `check-scope-test.sh` (citing t0b-report.md:9), or reword the entry to say it is not yet in the backlog.
- **should** docs/briefs/m17/tune5/REPORT.md:219 "its hand-fix event line in run.log was appended late (part 13)": run.log has no r4 hand-fix line and no "part 13" text (grep of run.log for `r4`, `part 1x`, `late` finds only start, finish and commit lines) → drop the clause, or cite the actual run.log line if Claude has it.
- **should** docs/briefs/m17/tune5/r6-report.md:20 says "Update (f3)" is the first line of t2a-report.md and t2b-report.md; it is line 3 (line 1 is the title, both files) → change "the first line of" to "line 3 of".
- **should** docs/briefs/m17/tune5/REPORT.md:216 and :219 name commit ids, `Fable` and `run.log`, which the job's own stop line bans ("no names, ids, costs or log file names") → Claude picks: keep the brief's wording and drop the job's stop line, or shorten the names.
- **could** docs/briefs/m17/tune5/REPORT.md:217 disclosure (a) says commit 363d32e7's message "may not read the save rule yet"; the message says "is not yet allowed to read the save rule" → quote the message wording exactly.

## Decisions to confirm

- The 6-parameter `stopApp` moved to the tools backlog (REPORT.md:228, :187). REVIEW.md:22 and :54 record it as an open must with a value-object question for the owner, and the wave12 review (docs/briefs/m17/tune5/wave12-review-report.md:12) asked for it to be marked open. Claude should confirm the downgrade.
- Disclosure (d) (REPORT.md:220) states f4's all-broke result as fact. f4-report.md:18-19 says its PASS line was not shown and `sim-test.sh` was not run, so the claim rests on f4's report alone. Claude should confirm it accepts the claim or run the check.
- r6-report.md Question 3: `## Hand-over` placed before the three closing sections. Not a defect; Claude's call.

## Could not check

- `tools/mine.sh` result `RESULT: ok: 0 ...` (r6-report.md:18): run.log has no check line for r6 (lines 682-688 show start, finish and commit only), so the result is the worker's claim.
- docs/briefs/templates/COMMON.md was not read (not in this brief's read list), so the `## Hand-over` requirement was not checked.
- The `8 +-` stat for 363d32e7 and the file lists of 1f4376c7 and 363d32e7 were read with `git show --stat`; the 300-seed figure in f4-report.md:23 was not re-run.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

No commit: this review changes no code and no document except this report, so there is nothing to commit by this job.

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

tune5 wave18 review (r6): reviewed against the brief, guidelines and run.log; 1 must and 3 should findings open in REPORT.md and r6-report.md (t0b backlog entry, r4 run.log claim, Update (f3) line number, names vs stop line); stopApp downgrade awaits Claude.

## Delete

- none
