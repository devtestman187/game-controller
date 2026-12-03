job: kit1 kr — REFUSALS.md stops writing worker log file names (K-c, owner Q9): rows hold job names only, five columns
stop: no change to what refusals.dart reads or to the park and stop logic; the runner still reads the worker log internally; docs/driver-kit.md and tools/check.sh are not touched (job ka)
read: docs/briefs/templates/COMMON.md · tools/run-refusals.sh:11-45 (refusal_worker_log, refusals_scan: the row at :35-36) and :62-70 (refusals_killed) · tools/verify-batch.sh:136-160 (the awk that reads rows) · tools/tests/run-refusals-test.sh:37-135 (cases that pin the header and rows) · tools/tests/verify-batch-test.sh:120-165 · tools/tests/run-wave-refusals-test.sh:35-60 · tools/tests/run-wave-refusals2-test.sh:35-50 · tools/tests/run-wave-refusals3-test.sh:34-62 · tools/tests/run-wave-refusals4-test.sh:60-95
changes: REFUSALS.md header and rows (the `worker log` column is removed: `| job | kind | total | counted | stop |`) · refusals_scan row · refusals_killed row
tests-first: change the expected rows in the tests first and add the no-path case; run `bash tools/tests/run-refusals-test.sh` and quote its FAIL lines (the red run); then change the scripts
owner: "check.sh and REFUSALS.md stop writing home paths and log file names." (owner, Q9, Dec 2). Where the job-to-worker-log mapping is written today: tools/flash.sh:468 and :567 (the `worker exit ..., log <path>` line of the wrapper log), read by refusal_worker_log in tools/run-refusals.sh:11.
dirty: none
do:
1 tools/run-refusals.sh: the header written at :35 and in refusals_killed becomes `| job | kind | total | counted | stop |` with `|---|---|---|---|---|`; the row printf at :36 drops the worker log cell; refusals_killed writes `| <job> | killed | UNKNOWN | UNKNOWN | UNKNOWN |`. The variable `wlog` stays for the reader call only and is never written to a file. Keep every note text as it is.
2 tools/verify-batch.sh:136-160: read the new five columns (job is the second field of the split line, kind the third, stop the last cell before the closing bar); the stop value test and the superseded logic keep their meaning. Old REFUSALS.md files with six columns need not parse.
3 Update the literal rows and headers in tools/tests/run-refusals-test.sh, verify-batch-test.sh and run-wave-refusals-test.sh, -refusals2-, -refusals3-, -refusals4- (each `row_has`, `grep -qxF` and `printf` row: remove the log cell, for example `| ra | job | 1 | 0 | 1 |`). Use the Edit tool, one edit per line.
4 One new case in tools/tests/run-refusals-test.sh: after a normal scan, every row of REFUSALS.md has no `/` and no `.log` (assert with grep), so no absolute path and no log file name is written.
5 Run `bash tools/tests/run-refusals-test.sh`, `bash tools/tests/verify-batch-test.sh` and the four `bash tools/tests/run-wave-refusals<n>-test.sh` scripts (the first has no number), each by itself; all pass. Run tests only through those scripts. No Dart file changes, so `dart analyze` has nothing to check; say so. Report: the red FAIL lines, the green runs, and any other script or doc you found that parses the REFUSALS.md columns (file:line).
allow: tools/run-refusals.sh · tools/verify-batch.sh · tools/tests/run-refusals-test.sh · tools/tests/verify-batch-test.sh · tools/tests/run-wave-refusals-test.sh · tools/tests/run-wave-refusals2-test.sh · tools/tests/run-wave-refusals3-test.sh · tools/tests/run-wave-refusals4-test.sh · docs/briefs/m17/kit1/kr-report.md
check: format
turns: 35
expected-min: 45
report: docs/briefs/m17/kit1/kr-report.md
