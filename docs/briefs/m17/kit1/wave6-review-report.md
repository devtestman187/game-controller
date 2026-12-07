# wave6 review of kit1 f5 (verify-batch rows by cell count; run.log and STOP.md masked)

## Summary
needs Claude
Counts: must 2 · should 2 · could 4 (diff 28ace374..d70c0304: 4 tools files, 2 tests, f5-report.md).
1. tools/run-jobs.sh:145: note()/result() write the raw line when tools/log-mask.sh is missing (`else cat`), so run.log keeps paths with no error.
2. tools/tests/verify-batch-test.sh:221: the six-cell stop case passes on the old code (old awk reads the counted `1` as stop), so it proves nothing about the new parser.
3. tools/verify-batch.sh:145: rows with another cell count are skipped silently, so a STOP row in another shape passes the check.
Tests not re-run by me (read-only job); the worker's counts are unverified (see Could not check).

## Findings
- **must** tools/run-jobs.sh:145 `note()` and `result()` (also line 146) write the unmasked line when tools/log-mask.sh is absent (`else cat`), so run.log keeps home paths and worktree names with no error → pipe unconditionally through `bash tools/log-mask.sh` as the brief asked, and let a missing filter fail loudly like run-stop.sh does.
- **must** tools/tests/verify-batch-test.sh:219 the `refusals-six-cell-stop` case (line 221) passes on the old code: the old awk prints field `$6`, the counted `1`, as the stop cell, so it also prints the same "no owner" FAIL → use counted `0` with stop `2` (`| k1 | job | worker log | 3 | 0 | 2 |`): old reads stop 0 and prints OK, new reads stop 2 and prints FAIL, so the case is red on the old code.
- **should** tools/verify-batch.sh:145 `if (n != 5 && n != 6) next` drops any row of another cell count without a line, so a STOP row in an unexpected shape never reaches the owner check → print a `FAIL refusals` (or UNKNOWN) line for each `|` row it cannot read.
- **should** tools/log-mask.sh:11 the drive rule `[A-Za-z]:` masks any one-letter token followed by a colon (`a: b` → `[masked] b`), not only drive paths → require a separator: `[A-Za-z]:[/\\]`, which still masks `the user profile folder\x` (the test at tools/tests/log-mask-test.sh:30 covers it).
- **could** tools/run-stop.sh:183 the `|| bad_input` tests only log-mask.sh's exit status, so a failed printf is not caught (report question 2) → harmless in practice (a dead filter is caught); add `set -o pipefail` for this command or leave it and say so.
- **could** tools/run-jobs.sh:146 the `result()` line is about 210 columns → split it over two lines, as the file's other long lines could be.
- **could** tools/tests/log-mask-test.sh:61 the `finished:` fixture line is about 130 columns → split it with a `\` continuation as the lines above it do.
- **could** docs/briefs/m17/kit1/f5-report.md:1 the report has no Summary block (run-findings.md records this) → add one at the top.

## Decisions to confirm
- tools/run-jobs.sh:145: masked lines also reach the console (`tee` prints them), not only run.log; the report says so, the brief did not ask for it.
- tools/verify-batch.sh:145: unknown cell counts are skipped, not reported; the brief asked for it, but it can hide a STOP.
- tools/verify-batch.sh:145: no writer of the six-cell row was found: `git grep` in tools/run-jobs.sh, run-stop.sh and run-refusals.sh finds no "worker log" header (only a `why` text in run-refusals.sh:24), so the six-cell reader may serve no current row (report question 1).
- tools/log-mask.sh:10: tokens starting with `~` or `\` are masked too; a run.log note with such a token loses it (brief-specified).

## Could not check
- The worker's test counts (log-mask 8/8, verify-batch 41/41, proc-mask 4, run-stop 40/40) were not re-run: this job is read-only.
- docs/coding-guidelines.md was searched by grep for line-length and shell rules only, not read whole.
- tools/run-refusals.sh, tools/proc-mask.sh, tools/tests/proc-mask-test.sh and tools/tests/run-stop-test.sh were not read; the reader lines of tools/wait-run.sh (108-357) were checked by grep only.
- docs/dev-tools.md and docs/flash-digest.md were not read for statements about what run.log and STOP.md hold.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

Review wave6 f5: verify-batch rows and log masking findings

Read-only review of 28ace374..d70c0304 against the brief and the rules. Two must findings: run-jobs.sh
falls back to raw lines when log-mask.sh is missing, and the six-cell stop test passes on the old code.
Two shoulds: verify-batch skips rows of other cell counts silently, and the drive rule masks any one-letter
token with a colon. No code changed.

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

kit1 wave6 review of f5 done (findings only, no code changed): open are 2 must (run-jobs.sh raw fallback; six-cell stop test passes on old code) and 2 should (verify-batch silent row skip; log-mask drive rule), plus the unverified test counts.

## Delete

- none
