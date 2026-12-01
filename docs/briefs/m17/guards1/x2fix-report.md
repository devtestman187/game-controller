# guards1 x2fix: report

Job: docs/briefs/m17/guards1/x2fix.md (model haiku, tests-first exempt: case 5 was written and run first).

## Files changed

- `tools/tests/run-wave-lib.sh`: `fixture` now ends with `cp -r "$template_repo" "$repo" || exit 2` (was `|| return 2`), so a missing template ends the test script; `run_jobs` now uses `timeout -k 5 30` (was `90`). These are the two values in `039fc63d`.
- `tools/tests/run-wave-test.sh`: new case 5 after case 4, before the `if [ "$fails" -gt 0 ]` block. Runs `fixture` in a subshell with `template_repo` set to a missing folder and echoes a marker after the call; passes only when the subshell's rc is 2 and the marker is not in its output.
- `docs/briefs/m17/guards1/x2fix-report.md`: this report.

No other file changed. Cases 1-4 are byte-identical to the previous version (the edit only inserts case 5).

## Red then green (tests-first)

Before the lib change (`|| return 2`), `bash tools/tests/run-wave-test.sh 2>&1 | tail -n 20` ended with:

    FAIL a fixture whose template repo is missing ends the test script with exit 2 (the line after it does not run)
    RESULT: FAILED: 1 of 5 case(s) failed

After the lib change (`|| exit 2`, timeout 30):

    PASS one wave's job past its limit is parked while its two siblings are committed, then the run stops naming it (19s)
    PASS a restart runs the parked job only and skips the two committed ones (exit 0)
    PASS a job over its 120-turn cap with result 0 and a report is accepted with the WARN and committed (exit 0)
    PASS a job over its 120-turn cap with result 5 is parked, not accepted (exit 1)
    PASS a fixture whose template repo is missing ends the test script with exit 2 (the line after it does not run)
    RESULT: ok: 5 case(s) passed

Case 1 took 19 s in the final run (16 s earlier), under the 30 s limit.

## Must-pass suites (each run once after the change, `| tail`/`grep -v warning`)

- run-wave-test: `RESULT: ok: 5 case(s) passed` (case 1 at 19 s).
- run-affected-test: `RESULT: ok: 8 case(s) passed`.
- run-jobs-split-test: `RESULT: ok: 13 case(s) passed`.
- run-stops-test: `RESULT: ok: 28 case(s) passed`.
- run-wire-test: `RESULT: FAILED: 5 of 12 case(s) failed`. Failing cases:
  - a failed check writes STOP.md with the cause and commits it (exit 1)
  - the STOP file writes STOP.md with its cause and commits it (exit 1)
  - result 4 with only generated churn (site/shots, the test's *-results.json) is applied (exit 0)
  - result 4 with only churn outside and a patch that does not apply copies the job's own paths (exit 0)
  - result 4 with only churn outside and an empty patch copies the job's own paths (exit 0)

  These runs end in seconds, not at a time limit. The log lines show `worker: claude` and `result 127 ()`, which looks like the worker command is not found in this environment. `run-wire-test.sh` does not source `run-wave-lib.sh` and does not use the two changed lines, so I believe my edit does not cause them. I did not confirm this against the base commit (that would need a git write, which I may not run).

## Checks

- `tools/mine.sh`: `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested` (run once after the final change; the changed files are shell, so nothing for dart to format or analyze). No fixes were needed.

## Review: one verdict for x2fix

Verdict: the change does what the brief says and nothing more. Case 5 fails with `return 2` and passes with `exit 2`.

Diff against `039fc63d`:
- The lib's `fixture` and `run_jobs` now match the `039fc63d` lines (`|| exit 2`, `timeout -k 5 30`). Both were moved in an earlier job; x2fix restores them.
- The old case bodies 1-4 match `039fc63d` line for line (they sit at 141-195 there, 33-87 now). The diff against `039fc63d` otherwise shows the setup code moved into `run-wave-lib.sh`, which earlier jobs did, and is not part of x2fix.
- Case 5 is the only addition.

## Refused commands

None. Every command was a plain test run, a `git show`/`git diff` read, or `tools/mine.sh`.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

guards1 x2fix: fixture exits on a missing template, run_jobs limit 30 s

The fixture copy used `|| return 2`, which only returned from the fixture
call, so the test case ran on with no repo. It now uses `|| exit 2`, which
ends the test script as the old lib did.
run_jobs had a 90 s limit; it is back to 30 s, the value in 039fc63d.
Case 5 of run-wave-test.sh pins the exit: it fails with `return 2` and
passes with `exit 2`. Cases 1-4 are unchanged.

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

guards1 x2fix: done: fixture exits 2 on a missing template, run_jobs 30 s, case 5 pins it (red, then 5/5 green); open: run-wire-test has 5 of 12 failing (worker result 127 in this environment, not confirmed against base).

## Delete

- none

## Questions

1. run-wire-test: 5 of 12 fail with `result 127` (worker `claude` not found here). Is that an environment issue, or should the wire test be fixed in its own job?
2. Should the base commit be run to confirm the 5 wire-test failures predate x2fix? I could not do that here without a git write.
