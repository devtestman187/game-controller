STOP 2026-12-01 19:49:06 docs/briefs/m17/tools6
cause: checks failed twice on the combined tree after k3 k2 k4
class: check-failed
repair: run tools/check.sh <suite> for the failing name above, fix the one cause, append "HAND-FIX <job>: ..." to run.log and restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  FAIL  tools       (exit 1, 499s)  log: C:\Users\mrman\AppData\Local\Temp/thumbparty-check-20261201-194030/tools.log
        FAIL  tools/tests/run-wire-test.sh (31s)
          FAIL a failed check writes STOP.md with the cause and commits it (exit 1)
          FAIL result 4 with only generated churn (site/shots, the test's *-results.json) is applied (exit 0)
          FAIL result 4 with only churn outside and a patch that does not apply copies the job's own paths (exit 0)
          FAIL result 4 with only churn outside and an empty patch copies the job's own paths (exit 0)
        FAIL  tools/tests/run-wire2-test.sh (14s)
  (+3 more)
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-12-01 19:24:11 RUN_MAX_MIN=388 min (computed backstop of the jobs still to do)
  2026-12-01 19:24:12 start at 1f1eac35 on m17
  2026-12-01 19:24:12 worker: claude
  2026-12-01 19:24:12 refusals guard: park (guards1)
  2026-12-01 19:24:13 proc-sweep: proc-sweep: 0 process(es) listed (0 orphaned flutter_tester/dart)
  2026-12-01 19:24:38 phase: preflight
  2026-12-01 19:24:46 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-12-01 19:24:46 REFUSAL UNKNOWN preflight: no worker log line
  2026-12-01 19:25:07 phase: worker (preflight took 29s)
  2026-12-01 19:25:07 start k4
  2026-12-01 19:25:33 start k2
  2026-12-01 19:25:58 start k3
  2026-12-01 19:28:10 k3 finished: result 0 (12 turns, 2 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 20/260897/25782/18542
  2026-12-01 19:28:22 k2 finished: result 0 (14 turns, 2 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 22/226586/15365/6855
  2026-12-01 19:31:46 k4 finished: result 0 (30 turns, 6 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 38/1112903/73992/32653
  2026-12-01 19:31:48 phase: tests-first (worker took 401s)
  2026-12-01 19:31:49 phase: check (tests-first took 1s)
  2026-12-01 19:31:50 combined check: skips protocol connection metrics kit look arena puzzle host phone tv (no job's change reaches them)
  2026-12-01 19:40:27 checks failed; fetching packages and trying once more
  2026-12-01 19:49:06 STOPPED: checks failed twice on the combined tree after k3 k2 k4
