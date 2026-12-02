STOP 2026-12-02 01:46:39 docs/briefs/m17/tools6
cause: checks failed twice on the combined tree after k14b
class: check-failed
repair: run tools/check.sh <suite> for the failing name above, fix the one cause, append "HAND-FIX <job>: ..." to run.log and restart (docs/flash-digest.md "Repair a stop").
  FAIL  tools       (exit 1, 520s)  log: C:\Users\mrman\AppData\Local\Temp/thumbparty-check-20261202-013741/tools.log
        FAIL  tools/tests/refusals-test.sh (40s)
          FAIL k2 (rc 1, last: refusals: 7 stop 3 counted 4)
          FAIL k6 (rc 1, last: refusals: 13 stop 9 counted 4)
          FAIL syn-stop (rc 1, last: refusals: 55 stop 47 counted 8)
failing tests and errors (run-check.log):
  FAIL  tools       (exit 1, 520s)  log: C:\Users\mrman\AppData\Local\Temp/thumbparty-check-20261202-013741/tools.log
        FAIL  tools/tests/refusals-test.sh (40s)
          FAIL k2 (rc 1, last: refusals: 7 stop 3 counted 4)
          FAIL k6 (rc 1, last: refusals: 13 stop 9 counted 4)
          FAIL syn-stop (rc 1, last: refusals: 55 stop 47 counted 8)
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-12-02 01:21:18 phase: worker (preflight took 28s)
  2026-12-02 01:21:19 skip k10a (already done)
  2026-12-02 01:21:19 skip k10b (already done)
  2026-12-02 01:21:20 skip k11 (already done)
  2026-12-02 01:21:40 phase: worker (worker took 22s)
  2026-12-02 01:21:41 skip k12 (already done)
  2026-12-02 01:21:41 skip k13 (already done)
  2026-12-02 01:21:42 skip fx1 (already done)
  2026-12-02 01:22:02 phase: worker (worker took 22s)
  2026-12-02 01:22:03 skip k14a (already done)
  2026-12-02 01:22:04 skip fx2 (already done)
  2026-12-02 01:22:04 skip fx3 (already done)
  2026-12-02 01:22:25 phase: worker (worker took 23s)
  2026-12-02 01:22:25 start k14b
  2026-12-02 01:28:35 k14b finished: result 0 (32 turns, 5 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 32/796071/71130/41041
  2026-12-02 01:28:37 phase: tests-first (worker took 372s)
  2026-12-02 01:28:38 phase: check (tests-first took 1s)
  2026-12-02 01:28:42 combined check: skips protocol connection metrics kit look arena puzzle host phone tv (no job's change reaches them)
  2026-12-02 01:37:39 checks failed; fetching packages and trying once more
  2026-12-02 01:46:39 STOPPED: checks failed twice on the combined tree after k14b
