STOP 2026-12-02 10:10:44 docs/briefs/m17/tune5
cause: checks failed twice on the combined tree after t2a
class: check-failed
repair: run tools/check.sh <suite> for the failing name above, fix the one cause, append "HAND-FIX <job>: ..." to run.log and restart (docs/flash-digest.md "Repair a stop").
  FAIL  tools       (exit 1, 524s)  log: C:\Users\mrman\AppData\Local\Temp/thumbparty-check-20261202-100126/tools.log
        FAIL  tools/tests/sim-test.sh (18s)
          FAIL saveFirst nights hold more Bolts after stop 1 than buildAtOnce nights, over 200 seeds
          FAIL tools/sim/strategies_test.dart
failing tests and errors (run-check.log):
  FAIL  tools       (exit 1, 524s)  log: C:\Users\mrman\AppData\Local\Temp/thumbparty-check-20261202-100126/tools.log
        FAIL  tools/tests/sim-test.sh (18s)
          FAIL saveFirst nights hold more Bolts after stop 1 than buildAtOnce nights, over 200 seeds
          FAIL tools/sim/strategies_test.dart
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-12-02 09:49:46 phase: preflight
  2026-12-02 09:49:54 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-12-02 09:49:54 REFUSAL UNKNOWN preflight: no worker log line
  2026-12-02 09:50:15 phase: worker (preflight took 29s)
  2026-12-02 09:50:16 skip t0b (already done)
  2026-12-02 09:50:36 phase: worker (worker took 21s)
  2026-12-02 09:50:37 skip t0 (already done)
  2026-12-02 09:50:57 phase: worker (worker took 21s)
  2026-12-02 09:50:58 skip t1a (already done)
  2026-12-02 09:51:19 phase: worker (worker took 22s)
  2026-12-02 09:51:19 skip t1b (already done)
  2026-12-02 09:51:40 phase: worker (worker took 21s)
  2026-12-02 09:51:40 resume t2a (applied by hand, not committed yet)
  2026-12-02 09:51:41 phase: tests-first (worker took 1s)
  2026-12-02 09:51:47 tests-first ok: tools/sim/strategies_test.dart fails on the old code
  2026-12-02 09:52:05 phase: check (tests-first took 24s)
  2026-12-02 09:52:10 combined check: the tools suite runs (a job changed a file under tools/)
  2026-12-02 09:52:10 selftest scope: every script (no test names the changed files)
  2026-12-02 10:01:23 checks failed; fetching packages and trying once more
  2026-12-02 10:10:43 STOPPED: checks failed twice on the combined tree after t2a
