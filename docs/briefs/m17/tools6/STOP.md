STOP 2026-12-02 02:13:25 docs/briefs/m17/tools6
cause: checks failed twice on the combined tree after k14b
class: check-failed
repair: run tools/check.sh <suite> for the failing name above, fix the one cause, append "HAND-FIX <job>: ..." to run.log and restart (docs/flash-digest.md "Repair a stop").
  FAIL  tools       (exit 1, 521s)  log: C:\Users\mrman\AppData\Local\Temp/thumbparty-check-20261202-020427/tools.log
        FAIL  tools/tests/refusals-test.sh (39s)
          FAIL syn-stop (rc 1, last: refusals: 55 stop 47 counted 8)
failing tests and errors (run-check.log):
  FAIL  tools       (exit 1, 521s)  log: C:\Users\mrman\AppData\Local\Temp/thumbparty-check-20261202-020427/tools.log
        FAIL  tools/tests/refusals-test.sh (39s)
          FAIL syn-stop (rc 1, last: refusals: 55 stop 47 counted 8)
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-12-02 01:48:41 phase: worker (preflight took 23s)
  2026-12-02 01:48:41 skip k10a (already done)
  2026-12-02 01:48:42 skip k10b (already done)
  2026-12-02 01:48:42 skip k11 (already done)
  2026-12-02 01:48:58 phase: worker (worker took 16s)
  2026-12-02 01:48:58 skip k12 (already done)
  2026-12-02 01:48:58 skip k13 (already done)
  2026-12-02 01:48:59 skip fx1 (already done)
  2026-12-02 01:49:14 phase: worker (worker took 17s)
  2026-12-02 01:49:15 skip k14a (already done)
  2026-12-02 01:49:15 skip fx2 (already done)
  2026-12-02 01:49:16 skip fx3 (already done)
  2026-12-02 01:49:31 phase: worker (worker took 17s)
  2026-12-02 01:49:31 start k14b
  2026-12-02 01:55:21 k14b finished: result 0 (32 turns, 5 min) model claude-haiku-5-5, ladder 2, tokens in/read/write/out 32/748374/69810/39417
  2026-12-02 01:55:23 phase: tests-first (worker took 352s)
  2026-12-02 01:55:24 phase: check (tests-first took 1s)
  2026-12-02 01:55:28 combined check: skips protocol connection metrics kit look arena puzzle host phone tv (no job's change reaches them)
  2026-12-02 02:04:25 checks failed; fetching packages and trying once more
  2026-12-02 02:13:25 STOPPED: checks failed twice on the combined tree after k14b
