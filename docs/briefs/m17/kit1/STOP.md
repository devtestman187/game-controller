STOP 2026-12-02 22:12:52 docs/briefs/m17/kit1
cause: checks failed twice on the combined tree after k6 ka ke
class: check-failed
repair: run tools/check.sh <suite> for the failing name above, fix the one cause, append "HAND-FIX <job>: ..." to run.log and restart (docs/flash-digest.md "Repair a stop").
  FAIL  tools       (exit 2, 674s)  log: tools.log in the newest thumbparty-check-* folder under the system temp dir
        TIMEOUT tools/tests/brief-check-workers-test.sh (121s)
        TIMEOUT: tools/tests/brief-check-workers-test.sh exceeded 120s
        TIMEOUT tools/tests/probe-deps-test.sh (120s)
        TIMEOUT: tools/tests/probe-deps-test.sh exceeded 120s
failing tests and errors (run-check.log):
  FAIL  tools       (exit 2, 674s)  log: tools.log in the newest thumbparty-check-* folder under the system temp dir
        TIMEOUT tools/tests/brief-check-workers-test.sh (121s)
        TIMEOUT: tools/tests/brief-check-workers-test.sh exceeded 120s
        TIMEOUT tools/tests/probe-deps-test.sh (120s)
        TIMEOUT: tools/tests/probe-deps-test.sh exceeded 120s
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-12-02 21:41:15 skip k3 (already done)
  2026-12-02 21:41:16 skip k4 (already done)
  2026-12-02 21:41:31 phase: worker (worker took 16s)
  2026-12-02 21:41:32 skip k2 (already done)
  2026-12-02 21:41:32 skip k5 (already done)
  2026-12-02 21:41:32 skip kr (already done)
  2026-12-02 21:41:48 phase: worker (worker took 17s)
  2026-12-02 21:41:49 start ka
  2026-12-02 21:42:14 start k6
  2026-12-02 21:45:19 start ke
  2026-12-02 21:45:21 k6 finished: result 0 (30 turns, 2 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 38/668496/45164/26338
  2026-12-02 21:45:23 refusals k6: counted 1, stop 0
  2026-12-02 21:45:45 ka finished: result 0 (28 turns, 3 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 30/718997/63637/29617
  2026-12-02 21:46:57 ke finished: result 0 (14 turns, 1 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 20/246755/26285/14120
  2026-12-02 21:46:59 phase: tests-first (worker took 311s)
  2026-12-02 21:47:00 phase: check (tests-first took 1s)
  2026-12-02 21:47:02 combined check: the tools suite runs (a job changed a file under tools/)
  2026-12-02 21:47:03 selftest scope: every script (a changed file is check.sh)
  2026-12-02 22:00:54 checks failed; fetching packages and trying once more
  2026-12-02 22:12:52 STOPPED: checks failed twice on the combined tree after k6 ka ke
