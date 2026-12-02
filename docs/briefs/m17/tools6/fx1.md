job: tools6 fx1 — brief-check: a non-digit turns on a Haiku brief FAILs; the cap is one named value
stop: no other brief-check rule changes; the sonnet rule stays
read: docs/briefs/templates/COMMON.md · tools/brief-check-rules.sh:1-40 · tools/tests/brief-check-rules-test.sh:1-34 (whole file)
changes: tools/brief-check-rules.sh (`turns:` rule :14-21: non-digit FAIL message; a named cap value HAIKU_MAX_TURNS=35) · tools/tests/brief-check-rules-test.sh (new cases)
model: haiku
turns: 35
expected-min: 30
owner: "1A, 2B, 3A" · "1A, 2A" · "1A" · "A" · "All your picks" (Dec 1: 4A the guard gaps go first, each with a fail-first test; limits stay: 120 s per test script, 30 s per run_jobs, Haiku turns 35)
do:
1 Change files only with Edit; a new file: empty old_string. If Edit refuses to create the new file: stop and report; never a Bash redirect. Run tests only as plain `bash tools/tests/<name>.sh 2>&1 | tail -n 30`, one per call. Format with `tools/fmt.sh <path>` only. Never: `> file`, /tmp, NAME=value, unset, export, env, for loops, `time`, `command -v`, `$(...)`, `$?`, `awk`, `date`, `<(...)`, `bash -c`, and never load a runner file outside a test. A refused command is reported once and never sent again in any form (not split, not shortened, not via another shell). If it was a plain read, get the content once with the Read or Grep tool; otherwise go on without it. A refused write, delete, move, git write, redirect, outside path or settings command: STOP at once and say so in the report.
2 Budget: at most 32 tool calls (a call sent together with others in one reply counts one each); count them; the report is call 32 at the latest; at the budget write the report with what is done and stop; never ask for more. Read each range in one Read; the report is written once. A design question, a TIMEOUT, or a test case needing more than 30 s: STOP at once and say so in the report; the limits stay (owner).
3 Tests first, in tools/tests/brief-check-rules-test.sh (named here in allow:): a Haiku brief with `turns: about 50` FAILs (red on the old code: it passes silently); a brief with no model line and `turns: 36` FAILs (if it already FAILs on the old code: label the case a regression guard in a comment). Run once; quote the red.
4 tools/brief-check-rules.sh: a non-digit `turns:` on a Haiku brief (or one with no model line) FAILs with a message naming the value; the 35 becomes one named value used in the check and the message.
5 Run the test (green) and `bash tools/tests/brief-check-test.sh 2>&1 | tail -n 30`. Quote RESULT lines.
6 dart analyze on every changed .dart file (and tools/fmt.sh on it) before the report; the report has a `## Summary` block in its first 40 lines.
allow: tools/brief-check-rules.sh · tools/tests/brief-check-rules-test.sh · docs/briefs/m17/tools6/fx1-report.md
check: format
review: Read docs/briefs/m17/tools6/fx1.md, fx1-report.md, the diff of the changed files, coding-guidelines.md and review-rules.md only; keep your reasoning short. One verdict for fx1 against its brief: list every departure; confirm only the allowed files changed. Use relative paths only; no awk program with `>`; besides the commands your own review brief names, read only with Read, Grep, `sed -n`, `cat`; a refused command is reported once and not sent again.
report: docs/briefs/m17/tools6/fx1-report.md
