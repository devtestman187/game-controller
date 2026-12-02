STOP 2026-12-02 00:52:29 docs/briefs/m17/tools6
cause: checks failed twice on the combined tree after fx2 k14a fx3
class: check-failed
repair: run tools/check.sh <suite> for the failing name above, fix the one cause, append "HAND-FIX <job>: ..." to run.log and restart (docs/flash-digest.md "Repair a stop").
  FAIL  tools       (exit 1, 546s)  log: C:\Users\mrman\AppData\Local\Temp/thumbparty-check-20261202-004301/tools.log
        FAIL  tools/tests/refusals-test.sh (50s)
          FAIL k2 (rc 1, last: refusals: 7 stop 4 counted 3)
          FAIL k5 (rc 1, last: refusals: 13 stop 3 counted 10)
          FAIL k6 (rc 1, last: refusals: 13 stop 10 counted 3)
          FAIL syn-stop (rc 1, last: refusals: 55 stop 51 counted 4)
failing tests and errors (run-check.log):
  FAIL  tools       (exit 1, 546s)  log: C:\Users\mrman\AppData\Local\Temp/thumbparty-check-20261202-004301/tools.log
        FAIL  tools/tests/refusals-test.sh (50s)
          FAIL k2 (rc 1, last: refusals: 7 stop 4 counted 3)
          FAIL k5 (rc 1, last: refusals: 13 stop 3 counted 10)
          FAIL k6 (rc 1, last: refusals: 13 stop 10 counted 3)
          FAIL syn-stop (rc 1, last: refusals: 55 stop 51 counted 4)
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-12-02 00:25:47 skip k10a (already done)
  2026-12-02 00:25:47 skip k10b (already done)
  2026-12-02 00:25:48 skip k11 (already done)
  2026-12-02 00:26:03 phase: worker (worker took 17s)
  2026-12-02 00:26:03 skip k12 (already done)
  2026-12-02 00:26:04 skip k13 (already done)
  2026-12-02 00:26:04 skip fx1 (already done)
  2026-12-02 00:26:20 phase: worker (worker took 17s)
  2026-12-02 00:26:20 start k14a
  2026-12-02 00:26:46 start fx2
  2026-12-02 00:27:11 start fx3
  2026-12-02 00:30:47 fx2 finished: result 0 (21 turns, 3 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 28/423947/33768/15631
  2026-12-02 00:31:34 k14a finished: result 0 (33 turns, 4 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 34/648504/49971/23005
  2026-12-02 00:33:49 fx3 finished: result 0 (5 turns, 0 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 8/154544/4332/2224
  2026-12-02 00:33:49 WARN: fx3 logged 5 turns, 0 min but ran 6 min wall: a resumed session's usage row covers its last resume only, its real turns are unknown
  2026-12-02 00:33:51 phase: tests-first (worker took 451s)
  2026-12-02 00:33:52 phase: check (tests-first took 1s)
  2026-12-02 00:33:56 combined check: skips protocol connection metrics kit look arena puzzle host phone tv (no job's change reaches them)
  2026-12-02 00:42:58 checks failed; fetching packages and trying once more
  2026-12-02 00:52:29 STOPPED: checks failed twice on the combined tree after fx2 k14a fx3
