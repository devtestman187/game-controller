# Review of wave 8 (g2d): refusals guard wired into the runner

## Summary

Verdict: small fixes. Counts: must 0, should 3, could 3.
Top three:
1. The guard turns off silently when run-refusals.sh is missing: every call is wrapped in `declare -F`, and only run-wave.sh sources the file (run-wave.sh:20).
2. No test covers the review row, the review STOP that ends the run, leftover_park, or the preflight row; the g2d cases are a to d only.
3. The 600-character cap in refusal_stop_text is a bare number (run-refusals.sh:71).

## Findings

- **should** tools/run-wave.sh:20 the refusals guard is fail-open: if run-refusals.sh is absent (or `dir` is unset), run-jobs.sh:261, run-jobs.sh:285, run-jobs.sh:371 and run-review.sh:83 and :134 skip every check silently, with no row and no note → source tools/run-refusals.sh from run-jobs.sh beside run-wave.sh (run-jobs.sh:93) and call the functions without the `declare -F` guards; confirm with Claude first, since the brief asked for the `${dir:-}` guard.
- **should** tools/tests/run-wave-refusals-test.sh:1 has no case for refusals_review (run-refusals.sh:55), refusals_end (run-refusals.sh:80, a review STOP ends the run STOPPED after commits), leftover_park (run-refusals.sh:96) or the preflight row (run-jobs.sh:285) → add cases in a new test file, each failing without its code (nothing in run-findings.md covers them).
- **should** tools/run-refusals.sh:71 `${t:0:600}` is a magic number → a named constant whose name carries the unit (e.g. OWNER_TEXT_MAX_CHARS) with a comment saying why 600.
- **could** tools/tests/run-wave-refusals-test.sh:13, :32, :48, :50, :63, :80 are over 120 columns → wrap them.
- **could** docs/driver-kit.md:61 says UNKNOWN means the worker printed no log line; run-refusals.sh (refusals_scan, line 17) also marks UNKNOWN when the reader prints no result line, and a review's UNKNOWN ends the run STOPPED → name both cases in the bullet.
- **could** tools/run-jobs.sh:82-84 lists the helpers the runner sources and leaves out run-refusals.sh → add it (run-wave.sh sources it).

## Decisions to confirm

- Preflight STOP lines (run-jobs.sh:285 → refusals_scan kind preflight → refusal-stops.txt → refusals_end, run-refusals.sh:80) end the run STOPPED after all jobs are committed; parks nothing; not in the driver-kit bullet.
- REFUSALS.md is never reset at a restart (refusals_start, run-refusals.sh:62, removes only refusal-stops.txt); old STOP rows stay, so verify-batch wants an `owner:` line for them even after a re-run passes.
- g2d itself used 48 turns over its cap of 35 and was accepted by the WARN rule (docs/briefs/m17/guards1/run.log:392); g2d-report.md does not mention it.
- Whether a review's UNKNOWN (not only its STOP) should end the run STOPPED.

## Could not check

- Red/green per case: I ran no tests (read-only job). The report gives only "4 of 4 red"; it does not name the red output for (a) to (c), so that claim stands unverified.
- run-steps.sh 249 lines, the sourced-alone check under set -u, and the five run-wire-test failures: not run here.
- refusal_tree (run-refusals.sh) takes `$PWD` where flash.sh (flash.sh:484) takes `$repo`; I did not read where `$repo` is set, so equality with `$PWD` is assumed.
- Formatting: dart format does not cover these shell files; line lengths were checked by grep only.

## Commit message — a draft

docs: review report for guards1 wave 8 (g2d)

Review of the g2d runner wiring (refusals guard in run-jobs, run-review and run-wave).
Findings: the guard is fail-open when run-refusals.sh is missing; no test covers the
review row, refusals_end, leftover_park or the preflight row; a bare 600 in
refusal_stop_text; three could-level doc and line-length items. No code changed.

## Status row

guards1 wave 8 (g2d) reviewed: verdict small fixes (0 must, 3 should, 3 could); open: the fail-open guard, the missing tests for review, leftover and preflight rows, the 600 constant, and four decisions for Claude.

## Delete

- none
