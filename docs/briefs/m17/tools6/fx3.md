job: tools6 fx3 — run-stop header and offsets, STOP.md cut case, turn-cap guard labels
stop: no behavior change in run-stop.sh (header comment and named values only); no case dropped
read: docs/briefs/templates/COMMON.md · tools/run-stop.sh:1-20 and :130-170 · tools/tests/run-stop-test.sh:225-260 · tools/tests/run-turn-cap-test.sh:40-70
changes: tools/run-stop.sh (header :9-14; offsets :142, :148, :162 become named values) · tools/tests/run-stop-test.sh (cut case using STOP_MAX_LINES) · tools/tests/run-turn-cap-test.sh (labels, case at_cap_other)
model: haiku
turns: 35
expected-min: 40
owner: "1A, 2B, 3A" · "1A, 2A" · "1A" · "A" · "All your picks" (Dec 1: 4A the guard gaps go first, each with a fail-first test; limits stay: 120 s per test script, 30 s per run_jobs, Haiku turns 35)
do:
1 Change files only with Edit; a new file: empty old_string. If Edit refuses to create the new file: stop and report; never a Bash redirect. Run tests only as plain `bash tools/tests/<name>.sh 2>&1 | tail -n 30`, one per call. Format with `tools/fmt.sh <path>` only. Never: `> file`, /tmp, NAME=value, unset, export, env, for loops, `time`, `command -v`, `$(...)`, `$?`, `awk`, `date`, `<(...)`, `bash -c`, and never load a runner file outside a test. A refused command is reported once and never sent again in any form (not split, not shortened, not via another shell). If it was a plain read, get the content once with the Read or Grep tool; otherwise go on without it. A refused write, delete, move, git write, redirect, outside path or settings command: STOP at once and say so in the report.
2 Budget: at most 32 tool calls (a call sent together with others in one reply counts one each); count them; the report is call 32 at the latest; at the budget write the report with what is done and stop; never ask for more. Read each range in one Read; the report is written once. A design question, a TIMEOUT, or a test case needing more than 30 s: STOP at once and say so in the report; the limits stay (owner).
3 Tests first: tools/tests/run-stop-test.sh: a case with more FAIL lines than STOP_MAX_LINES-10 that reaches the `(+N more)` cut, using STOP_MAX_LINES instead of the hard-coded 40 at :248 (it may pass on the old code: then label it a regression guard in a comment). tools/tests/run-turn-cap-test.sh: a comment labeling :55 and :62 regression guards (they pass on the old code); a case `turn_case at_cap_other 30 30 2` expecting RETURN 0 (use the file's own helper; read it first). Run both once; quote the output.
4 tools/run-stop.sh header (:9-14) lists the FAIL/TIMEOUT repair-note quotes; the numeric offsets at :142, :148, :162 become named values (readonly, near the other defaults). No behavior change.
5 Run run-stop-test.sh, run-turn-cap-test.sh and `bash tools/tests/run-stops-test.sh 2>&1 | tail -n 30` (green). Quote RESULT lines and seconds.
6 dart analyze on every changed .dart file (and tools/fmt.sh on it) before the report; the report has a `## Summary` block in its first 40 lines.
allow: tools/run-stop.sh · tools/tests/run-stop-test.sh · tools/tests/run-turn-cap-test.sh · docs/briefs/m17/tools6/fx3-report.md
check: format
review: Read docs/briefs/m17/tools6/fx3.md, fx3-report.md, the diff of the changed files, coding-guidelines.md and review-rules.md only; keep your reasoning short. One verdict for fx3 against its brief: list every departure; confirm only the allowed files changed. Use relative paths only; no awk program with `>`; besides the commands your own review brief names, read only with Read, Grep, `sed -n`, `cat`; a refused command is reported once and not sent again.
report: docs/briefs/m17/tools6/fx3-report.md
