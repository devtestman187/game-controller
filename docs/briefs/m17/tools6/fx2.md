job: tools6 fx2 — verify-batch wording and handcommit on a missing guard
stop: no other verify-batch rule changes
read: docs/briefs/templates/COMMON.md · tools/verify-batch.sh:135-185 · tools/tests/verify-batch-test.sh:1-30 and :170-200
changes: tools/verify-batch.sh (OK wording :168; handcommit :170 FAILs when run.log has `refusals guard: MISSING`) · tools/tests/verify-batch-test.sh (ends with a RESULT line; one MISSING case)
model: haiku
turns: 35
expected-min: 35
owner: "1A, 2B, 3A" · "1A, 2A" · "1A" · "A" · "All your picks" (Dec 1: 4A the guard gaps go first, each with a fail-first test; limits stay: 120 s per test script, 30 s per run_jobs, Haiku turns 35)
do:
1 Change files only with Edit; a new file: empty old_string. If Edit refuses to create the new file: stop and report; never a Bash redirect. Run tests only as plain `bash tools/tests/<name>.sh 2>&1 | tail -n 30`, one per call. Format with `tools/fmt.sh <path>` only. Never: `> file`, /tmp, NAME=value, unset, export, env, for loops, `time`, `command -v`, `$(...)`, `$?`, `awk`, `date`, `<(...)`, `bash -c`, and never load a runner file outside a test. A refused command is reported once and never sent again in any form (not split, not shortened, not via another shell). If it was a plain read, get the content once with the Read or Grep tool; otherwise go on without it. A refused write, delete, move, git write, redirect, outside path or settings command: STOP at once and say so in the report.
2 Budget: at most 32 tool calls (a call sent together with others in one reply counts one each); count them; the report is call 32 at the latest; at the budget write the report with what is done and stop; never ask for more. Read each range in one Read; the report is written once. A design question, a TIMEOUT, or a test case needing more than 30 s: STOP at once and say so in the report; the limits stay (owner).
3 Tests first, in tools/tests/verify-batch-test.sh: one case: a batch whose run.log has `refusals guard: MISSING` and a hand commit outside done.txt -> a handcommit FAIL naming it (today it SKIPs); the file ends with a `RESULT: <n> of <m> ...` line (copy the shape of other tests' RESULT lines: Grep one). Run once; quote the red.
4 tools/verify-batch.sh:168 OK wording: "none UNKNOWN (killed rows with an owner: line allowed)"; :170 handcommit FAILs, not SKIPs, when run.log has `refusals guard: MISSING`.
5 Run the test (green). Quote RESULT lines and seconds.
6 dart analyze on every changed .dart file (and tools/fmt.sh on it) before the report; the report has a `## Summary` block in its first 40 lines.
allow: tools/verify-batch.sh · tools/tests/verify-batch-test.sh · docs/briefs/m17/tools6/fx2-report.md
check: format
review: Read docs/briefs/m17/tools6/fx2.md, fx2-report.md, the diff of the changed files, coding-guidelines.md and review-rules.md only; keep your reasoning short. One verdict for fx2 against its brief: list every departure; confirm only the allowed files changed. Use relative paths only; no awk program with `>`; besides the commands your own review brief names, read only with Read, Grep, `sed -n`, `cat`; a refused command is reported once and not sent again.
report: docs/briefs/m17/tools6/fx2-report.md
