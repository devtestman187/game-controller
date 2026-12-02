STOP 2026-12-01 19:17:23 docs/briefs/m17/tools6
cause: checks failed twice on the combined tree after k4 k3 k4b
class: check-failed
repair: run tools/check.sh <suite> for the failing name above, fix the one cause, append "HAND-FIX <job>: ..." to run.log and restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  FAIL  tools       (exit 1, 455s)  log: C:\Users\mrman\AppData\Local\Temp/thumbparty-check-20261201-190928/tools.log
        FAIL  tools/tests/process3-fix1-test.sh (30s)
          FAIL a wave's second job over its own limit is parked while the first finishes and is committed (11s) (rc=1, last: RESULT: STOPPED: jobs that failed or passed their limit (parked, not committed): quick slow (their logs: docs/briefs/fix/flash-<job>.log) owner decision: refused commands: slow:...
          FAIL a failed format check stops at once with one check run and no package fetch (0 run(s), 7s, exit 1) (rc=1, last: RESULT: STOPPED: jobs that failed or passed their limit (parked, not committed): runjob (their logs: docs/briefs/fix/flash-<job>.log) owner decision: refused commands: runjob:...
          FAIL a failed suite is tried once more (0 check runs) and then stops the run (7s, exit 1) (rc=1, last: RESULT: STOPPED: jobs that failed or passed their limit (parked, not committed): runjob (their logs: docs/briefs/fix/flash-<job>.log) owner decision: refused commands: runjob: no worker log...
        FAIL  tools/tests/run-base-test.sh (23s)
          FAIL a base that passes lets the wave start and the job finish with RESULT: DONE (exit 0)
  (+34 more)
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-12-01 18:55:13 start at 3ffdf955 on m17
  2026-12-01 18:55:13 worker: claude
  2026-12-01 18:55:13 refusals guard: park (guards1)
  2026-12-01 18:55:15 proc-sweep: proc-sweep: 0 process(es) listed (0 orphaned flutter_tester/dart)
  2026-12-01 18:55:15 run-base 3ffdf955df10d546a86c304515a7f3cbe8362b79
  2026-12-01 18:55:43 phase: preflight
  2026-12-01 18:55:49 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-12-01 18:55:49 REFUSAL UNKNOWN preflight: no worker log line
  2026-12-01 18:56:05 phase: worker (preflight took 22s)
  2026-12-01 18:56:05 start k4
  2026-12-01 18:56:31 start k4b
  2026-12-01 18:56:56 start k3
  2026-12-01 18:59:07 k4 finished: result 0 (22 turns, 3 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 24/389774/36769/13753
  2026-12-01 18:59:31 k3 finished: result 0 (13 turns, 2 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 20/296598/31087/24193
  2026-12-01 19:01:25 k4b finished: result 0 (6 turns, 0 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 14/207673/5560/3414
  2026-12-01 19:01:27 phase: tests-first (worker took 322s)
  2026-12-01 19:01:28 phase: check (tests-first took 1s)
  2026-12-01 19:01:30 combined check: skips protocol connection metrics kit look arena puzzle host phone tv (no job's change reaches them)
  2026-12-01 19:09:25 checks failed; fetching packages and trying once more
  2026-12-01 19:17:23 STOPPED: checks failed twice on the combined tree after k4 k3 k4b
