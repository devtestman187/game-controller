# kit1 kr: REFUSALS.md without the worker log column

## Summary

REFUSALS.md now has five columns, `| job | kind | total | counted | stop |`. The worker log file name is no longer written
to it: rows hold job names only. The runner still reads the worker log internally; the park and stop logic and what
refusals.dart reads are unchanged.

Changed (all inside allow:):
- tools/run-refusals.sh: the header at :35 and in refusals_killed; the row printf at :36 drops the worker log cell;
  refusals_killed writes `| <job> | killed | UNKNOWN | UNKNOWN | UNKNOWN |`. The dead `wlog="no log"` assignment is removed
  (wlog stays only for the reader call). The header comment says REFUSALS.md holds no path, log name or worktree name.
  Note texts are unchanged.
- tools/verify-batch.sh:142-154: the awk reads $2 job, $3 kind, $4 total, $6 stop (into the tab row as job, kind, total,
  stop, so the stop test and the superseded logic keep their `$4`). The preflight exemption is now `$2 == "preflight"`
  (see Decisions). The header comment at :30-32 no longer mentions the `no log` column.
- tools/tests/run-refusals-test.sh: expected rows and header changed first (tests-first); case 16 added: after a scan,
  no row has `/`, `.log` or `flash-`.
- tools/tests/verify-batch-test.sh, run-wave-refusals-test.sh, -refusals2-, -refusals3-, -refusals4-: literal rows and
  header updated to five columns (no other change).

Tests seen in this job:
- Red run, `bash tools/tests/run-refusals-test.sh` before the script change: `RESULT: FAILED: 9 of 31 case(s) failed`.
  The FAIL lines:
  - FAIL a STOP refusal returns 1, gets its row, a REFUSAL STOP note and a line in refusal-stops.txt (rc 1)
  - FAIL REFUSALS.md starts with the header row
  - FAIL a COUNTED refusal returns 0, gets its row and one counted note, no command line (rc 0)
  - FAIL a job with 0 refusals has a row of zeros and returns 0 (rc 0)
  - FAIL a wrapper log without a worker log line is UNKNOWN (row UNKNOWN, note, stops file) and returns 1 (rc 1)
  - FAIL a worker log that is not JSON is UNKNOWN in all three numbers and returns 1 (rc 1)
  - FAIL the preflight's missing worker log line is a row and a note, not a line in refusal-stops.txt (rc 1)
  - FAIL a review's STOP has a row of kind review and a line in refusal-stops.txt (rc 1)
  - FAIL REFUSALS.md rows hold no path, no log file name and no flash- worktree name
- Green runs after the script change (each run by itself):
  - run-refusals-test.sh: `RESULT: ok: 31 case(s) passed`
  - verify-batch-test.sh: `RESULT: ok: 38 case(s) passed`
  - run-wave-refusals-test.sh: `RESULT: ok: 4 case(s) passed`
  - run-wave-refusals2-test.sh: `RESULT: ok: 3 case(s) passed`
  - run-wave-refusals3-test.sh: `RESULT: ok: 2 case(s) passed`
  - run-wave-refusals4-test.sh: `RESULT: ok: 4 case(s) passed`
- `tools/mine.sh`: `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested` (no Dart file changed;
  dart analyze has nothing to check).
- The verify-batch and wave-refusals suites were edited to the new rows and ran green directly; they were not run red
  first (the brief asked for the red run on run-refusals-test only).

## Decisions

- The preflight exemption in verify-batch.sh was `$2 == "preflight" && $3 == "no log"`. The `no log` cell no longer
  exists, so it is now `$2 == "preflight"`. This is the same set in practice: flash.sh prints no worker log line for the
  preflight, so every preflight row is UNKNOWN with no log, and refusals_scan never runs the reader for it.
- Rows in verify-batch's tab output keep four fields (job, kind, total, stop) so the downstream `$4` stop tests stay as
  they were; `$3` is now total and is no longer read.
- Killed rows keep their `killed` kind and owner: rule; only the cell count changed.

## Self-check (docs/review-rules.md part A)

1. Host setups: not applicable; the change is runner and verify scripts, no host code. Covered by run-wave-refusals4 (killed rows).
2. Kept state: REFUSALS.md is created with the header on the first row and appended per run; run-refusals-test case 2, case 7 (rerun, one header).
3. Combinations: the killed row and the review STOP row are written in the new format; run-wave-refusals2 (review STOP) and run-wave-refusals4 (killed) pass; run-refusals-test cases 8, 9, 15.
4. Stayed inside allow:. No other file changed.
5. Nothing needed a stop.
6. Looks: not applicable (no UI).

## Questions and suggestions

1. tools/run-jobs.sh:285 (outside allow:) still says `# a row: \`no log\``. Stale comment; suggest a one-word change in a later job.
2. Old six-column REFUSALS.md files (written before this change) are not parsed: their cells shift, so verify-batch
   reads them wrongly. Brief said this is acceptable; flagging so an old batch is not checked again by hand.
3. Other readers of REFUSALS.md: tools/run-jobs.sh:189 (copies the file into the batch, no parse); the agent files
   .claude/agents/thumb-verify.md:14 and thumb-release.md:12 say "paste the table" (no column parse). No other column reader found.
4. docs/driver-kit.md and tools/check.sh were not touched (job ka).

## Commit message — a draft

refusals: REFUSALS.md rows hold job names only, no worker log column

REFUSALS.md drops its `worker log` column: the header is now `| job | kind | total | counted | stop |`.
A worker log file name or a worktree name must not be written to a committed file (owner decision, Q9 and Q12).
The runner still reads the worker log internally; park and stop logic are unchanged.
run-refusals.sh writes the new rows and the killed row; verify-batch.sh reads the five columns, and its
preflight exemption no longer needs the `no log` cell (kind preflight is enough).
Tests: the nine new expectations failed on the old script (red run), then the refusal, verify-batch and wave suites passed.
Old six-column REFUSALS.md files are not parsed.

## Status row

kit1 kr: REFUSALS.md has five columns with job names only (no log file name, no worktree name); scripts and tests
updated, refusal suites green (31/38/4/3/2/4). Open: tools/run-jobs.sh:285 comment still says `no log`; six-column files from before are not parsed.

## Delete

- none

## Hand-over

Files changed: tools/run-refusals.sh, tools/verify-batch.sh, tools/tests/run-refusals-test.sh, tools/tests/verify-batch-test.sh, tools/tests/run-wave-refusals-test.sh, tools/tests/run-wave-refusals2-test.sh, tools/tests/run-wave-refusals3-test.sh, tools/tests/run-wave-refusals4-test.sh, docs/briefs/m17/kit1/kr-report.md. No Dart file changed.
