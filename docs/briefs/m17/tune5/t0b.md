job: tune5 t0b — check-scope-test.sh: the nested selftest case runs with SELFTEST_ONLY unset
stop: no change to tools/selftest.sh, tools/check.sh, the runner or any other file; one case in one test file
read: docs/briefs/templates/COMMON.md · tools/tests/check-scope-test.sh:145-152 (an earlier case runs its subshell with `unset ... SELFTEST_ONLY`) · tools/tests/check-scope-test.sh:218-228 (the case "selftest.sh hides WORKER, NO_PUSH and CHECK_* from the tests": the nested `bash tools/selftest.sh "$tmp/envtests"` call)
changes: tools/tests/check-scope-test.sh (the nested selftest.sh call of the case "selftest.sh hides WORKER...")
tests-first: exempt a shell test; show the red run in the report
owner: "the nested selftest call runs with SELFTEST_ONLY unset, as the earlier case at about :150 does. allow: check-scope-test.sh only."
do:
1 Cause: the combined check exports SELFTEST_ONLY, and the nested selftest.sh then skips its e-test.sh, so the case fails inside the runner's check and passes alone. Change that one call so SELFTEST_ONLY is unset for it (for example prefix the command with `env -u SELFTEST_ONLY`, or add SELFTEST_ONLY to a surrounding unset). Net change at most 2 lines.
2 Red proof: first run `SELFTEST_ONLY=x-test.sh bash tools/tests/check-scope-test.sh` on the old file (the case must FAIL), then edit, then run it again the same way (the case must PASS). Plain commands, one per Bash call; never `>`, `tee`, `;`, `&&`, `time`; a refused command is not retried in another form (COMMON.md Bash line).
3 Report: the red and the green output lines for that case, and `bash tools/tests/check-scope-test.sh` plain without the variable (green).
allow: tools/tests/check-scope-test.sh · docs/briefs/m17/tune5/t0b-report.md
check: format
turns: 35
expected-min: 15
report: docs/briefs/m17/tune5/t0b-report.md
