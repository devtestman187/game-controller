STOP 2026-12-02 07:56:55 docs/briefs/m17/tune5
cause: checks failed twice on the combined tree after t0
class: check-failed
repair: run tools/check.sh <suite> for the failing name above, fix the one cause, append "HAND-FIX <job>: ..." to run.log and restart (docs/flash-digest.md "Repair a stop").
  FAIL  tools       (exit 1, 307s)  log: C:\Users\mrman\AppData\Local\Temp/thumbparty-check-20261202-075128/tools.log
        FAIL  tools/tests/check-scope-test.sh (23s)
          FAIL selftest.sh hides WORKER, NO_PUSH and CHECK_* from the tests
        FAIL  tools/tests/run-jobs-split-test.sh (10s)
          FAIL the sizes hold (runner 380 <= 380, wave 249, steps 252 and review 171 < 250)
failing tests and errors (run-check.log):
  FAIL  tools       (exit 1, 307s)  log: C:\Users\mrman\AppData\Local\Temp/thumbparty-check-20261202-075128/tools.log
        FAIL  tools/tests/check-scope-test.sh (23s)
          FAIL selftest.sh hides WORKER, NO_PUSH and CHECK_* from the tests
        FAIL  tools/tests/run-jobs-split-test.sh (10s)
          FAIL the sizes hold (runner 380 <= 380, wave 249, steps 252 and review 171 < 250)
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-12-02 07:29:26 reviewed wave1: 3 finding(s)
  RESULT: STOPPED: jobs that failed or passed their limit (parked, not committed): t1a (their logs: docs/briefs/m17/tune5/flash-<job>.log) owner decision: refused commands: t1a: tools/mine.sh 2>&1 | tail -n 60 | head -n 0; tools/mine.sh > "$TMPDIR/mine-out.txt" 2>&1; tail -n 40 "$TMPDIR/mine-out.txt"
  2026-12-02 07:41:22 RUN_MAX_MIN=282 min (computed backstop of the jobs still to do)
  2026-12-02 07:41:22 start at f69e93c1 on m17
  2026-12-02 07:41:22 worker: claude
  2026-12-02 07:41:22 refusals guard: park (guards1)
  2026-12-02 07:41:23 proc-sweep: proc-sweep: 0 process(es) listed (0 orphaned flutter_tester/dart)
  2026-12-02 07:41:23 removed the last stop's STOP.md
  2026-12-02 07:41:59 phase: preflight
  2026-12-02 07:42:05 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-12-02 07:42:05 REFUSAL UNKNOWN preflight: no worker log line
  2026-12-02 07:42:21 phase: worker (preflight took 22s)
  2026-12-02 07:42:21 start t0
  2026-12-02 07:45:38 t0 finished: result 0 (27 turns, 3 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 30/614072/54673/28330
  2026-12-02 07:45:40 phase: tests-first (worker took 199s)
  2026-12-02 07:45:40 phase: check (tests-first took 0s)
  2026-12-02 07:45:42 combined check: skips protocol connection metrics kit look arena puzzle host phone tv (no job's change reaches them)
  2026-12-02 07:45:42 selftest scope: only check-scope-test.sh,flash-prompt-test.sh,mine-test.sh,process3-fix1-test.sh,run-affected-test.sh,run-base-test.sh,run-gate-test.sh,run-jobs-split-test.sh,run-limits-test.sh,run-limits-wire-test.sh,run-stops-test.sh,run-wave-refusals-test.sh,run-wave-refusals2...
  2026-12-02 07:51:26 checks failed; fetching packages and trying once more
  2026-12-02 07:56:55 STOPPED: checks failed twice on the combined tree after t0
