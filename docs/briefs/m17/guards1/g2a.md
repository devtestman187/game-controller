job: guards1 g2a — tools/run-refusals.sh and its test, copied from try 3's evidence (nothing sources them yet)
stop: no change to any existing file; do not source the new script from the runner (a later job does); do not improve or reword the evidence
read: docs/briefs/templates/COMMON.md · docs/briefs/m17/guards1/evidence-g2-try3/run-refusals.sh.txt:1-119 (the whole new script; copy exactly) · docs/briefs/m17/guards1/evidence-g2-try3/run-refusals-test.sh.txt:1-198 (the whole new test; copy exactly) · owner Dec 1: "split g2 into small Haiku jobs through the runner, each a 35-turn cap"
changes: tools/run-refusals.sh (new: refusal_worker_log, refusal_tree, refusals_scan, refusal_stop_text) · tools/tests/run-refusals-test.sh (new)
model: haiku
turns: 35
expected-min: 20
tests-first: exempt the script and its test are new together and copied from evidence (the wave review judges the logic)
do:
1 Change files only with Edit (or Write for a new file). Run tests only as plain `bash tools/tests/<name>.sh` or with `2>&1 | tail -n 20`. Never: `> file`, /tmp, NAME=value, unset, export, env, for loops, `time`, `command -v`, `$(...)`, `$?`. A refused command is never reworded unless it was a plain read; write each refused command into your report. A refused write, delete, move, git write, redirect, outside path or settings command: STOP at once and say so in the report. No existing test can break (both files are new).
2 Write tools/run-refusals.sh with Write: the exact text of evidence-g2-try3/run-refusals.sh.txt (all 119 lines). Write tools/tests/run-refusals-test.sh: the exact text of evidence-g2-try3/run-refusals-test.sh.txt (all 198 lines).
3 Run `bash -n tools/run-refusals.sh` and `bash tools/tests/run-refusals-test.sh 2>&1 | tail -n 20`. Only PASS lines, under 90 s (put its seconds in the report). If a case fails, change nothing in the evidence: write the failing lines verbatim into the report and stop.
4 Report: both files copied exactly ("no departure" or every line you had to change and why), the test's last lines, every refused command.
allow: tools/run-refusals.sh · tools/tests/run-refusals-test.sh · docs/briefs/m17/guards1/g2a-report.md
check: format
review: for the wave review give one verdict for g2a; compare both files with the two evidence text files line by line and list every departure; judge the logic on its own too: the evidence code was never reviewed.
report: docs/briefs/m17/guards1/g2a-report.md
