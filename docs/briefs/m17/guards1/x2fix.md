job: guards1 x2fix — run-wave-lib.sh: fixture ends the script again (`|| exit 2`), run_jobs limit back to 30 s, plus one case that pins it
stop: nothing else in the lib or the test; no change to the 4 old case bodies (byte-identical to `git show 039fc63d:tools/tests/run-wave-test.sh`); no time limit other than 30
read: docs/briefs/templates/COMMON.md · tools/tests/run-wave-lib.sh:107-154 (build_template, fixture line 134, run_jobs line 145) · tools/tests/run-wave-test.sh:1-93 (case style, `report`, the last case at 79-86) · owner Dec 1: "1A, 2B, 3A" and "every time limit stays"
changes: tools/tests/run-wave-lib.sh (fixture `|| return 2` -> `|| exit 2`; run_jobs `timeout -k 5 90` -> `timeout -k 5 30`) · tools/tests/run-wave-test.sh (new case 5: fixture-missing-template)
model: haiku
turns: 35
expected-min: 25
tests-first: exempt the new case 5 is written and run first against the unchanged lib and must fail there (record the FAIL line in the report)
owner: 1A, 2B, 3A
do:
1 Change files only with Edit. Run tests only as plain `bash tools/tests/<name>.sh 2>&1 | tail -n 20`. Never: `> file`, /tmp, NAME=value, unset, export, env, for loops, `time`, `command -v`, `$(...)`, `$?`, `awk`, `date`, `<(...)`. A refused command is reported, never reworded, unless it was a plain read (search, print, listing). A refused test run is reported and not reworded. A refused write, delete, move, git write, redirect, outside path or settings command: STOP at once and say so in the report.
2 Tests first: in tools/tests/run-wave-test.sh add case 5 after case 4 (before the final `if [ "$fails" -gt 0 ]`), in the style of the others, ending with `report "<text>" "$r"`: inside a subshell `( ... )` set `template_repo` to a folder that does not exist, call `fixture` for a new case name, then run a line that proves it was reached (for example printing a marker); the case passes only when the subshell's rc is 2 and the marker line after the `fixture` call did not run. The subshell's output may go to a file under "$tmp". No comment instead of the test. Run `bash tools/tests/run-wave-test.sh 2>&1 | tail -n 20` BEFORE the lib change: case 5 must FAIL (with `return 2` the line after runs); put that FAIL line in the report.
3 In tools/tests/run-wave-lib.sh: change `cp -r "$template_repo" "$repo" || return 2` to `|| exit 2` (the lib is sourced, so this ends the test script), and `timeout -k 5 90` to `timeout -k 5 30` in run_jobs. Nothing else.
4 Must-pass, one at a time, each as `bash tools/tests/<name>.sh 2>&1 | tail -n 20`: run-wave-test (4 old cases plus case 5, each within 30 s), run-affected-test, run-jobs-split-test, run-stops-test (about 4 minutes: Bash timeout 600000), run-wire-test. If a case cannot pass with 30 s: STOP, change nothing else, and report which case and its seconds; never another value. Report: red line, green last lines, every refused command.
allow: tools/tests/run-wave-lib.sh · tools/tests/run-wave-test.sh · docs/briefs/m17/guards1/x2fix-report.md
check: format
review: for the wave review give one verdict for x2fix; DIFF the lib and the old case bodies against the old lines at 039fc63d (`git show 039fc63d:tools/tests/run-wave-test.sh`) and list every departure; judge case 5 on its own: it must fail with `return 2` and pass with `exit 2`.
report: docs/briefs/m17/guards1/x2fix-report.md
