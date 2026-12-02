STOP 2026-12-02 08:16:54 docs/briefs/m17/tune5
cause: jobs that failed or passed their limit (parked, not committed): t0 (their logs: docs/briefs/m17/tune5/flash-<job>.log) owner decision: refused commands: t0: s=$SECONDS; bash tools/tests/sim-steps-test.sh > /dev/null 2>&1; echo "exit $? in $((SECONDS - s)) s"; t0: start=$(date +%s); bash tools/tests/...
class: job-failed
repair: open the job's flash-<job>.log, apply its result by hand, append "HAND-FIX <job>: ..." to run.log, restart; two failed repairs of one job: report (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  FAIL  tools       (exit 1, 308s)  log: C:\Users\mrman\AppData\Local\Temp/thumbparty-check-20261202-080517/tools.log
        FAIL  tools/tests/check-scope-test.sh (22s)
          FAIL selftest.sh hides WORKER, NO_PUSH and CHECK_* from the tests
        FAIL  tools/tests/run-jobs-split-test.sh (10s)
          FAIL the sizes hold (runner 380 <= 380, wave 249, steps 252 and review 171 < 250)
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-12-02 08:10:44 STOPPED: checks failed twice on the combined tree after t0
  RESULT: STOPPED: checks failed twice on the combined tree after t0
  2026-12-02 08:11:16 RUN_MAX_MIN=282 min (computed backstop of the jobs still to do)
  2026-12-02 08:11:16 start at 4ec66adb on m17
  2026-12-02 08:11:16 worker: claude
  2026-12-02 08:11:16 refusals guard: park (guards1)
  2026-12-02 08:11:17 proc-sweep: proc-sweep: 0 process(es) listed (0 orphaned flutter_tester/dart)
  2026-12-02 08:11:17 removed the last stop's STOP.md
  2026-12-02 08:11:52 phase: preflight
  2026-12-02 08:11:59 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-12-02 08:11:59 REFUSAL UNKNOWN preflight: no worker log line
  2026-12-02 08:12:15 phase: worker (preflight took 23s)
  2026-12-02 08:12:15 start t0
  2026-12-02 08:16:50 t0 finished: result 0 (30 turns, 4 min) model claude-haiku-5-5, ladder 2, tokens in/read/write/out 48/1396079/72548/41054
  2026-12-02 08:16:52 REFUSAL STOP t0: s=$SECONDS; bash tools/tests/sim-steps-test.sh > /dev/null 2>&1; echo "exit $? in $((SECONDS - s)) s"
  2026-12-02 08:16:52 REFUSAL STOP t0: start=$(date +%s); bash tools/tests/sim-steps-test.sh > /dev/null 2>&1; rc=$?; end=$(date +%s); echo "exit $rc in $((end - start)) s"
  2026-12-02 08:16:52 REFUSAL STOP t0: date +%s; bash tools/tests/sim-steps-test.sh > /dev/null 2>&1; echo "exit $?"; date +%s
  2026-12-02 08:16:52 job t0 parked: refused commands (owner decision)
  2026-12-02 08:16:53 job t0 parked: its files are saved in .dart_tool/run-jobs/docs_briefs_m17_tune5/parked-t0.patch and out of the tree (the siblings' check does not see them)
  2026-12-02 08:16:53 STOPPED: jobs that failed or passed their limit (parked, not committed): t0 (their logs: docs/briefs/m17/tune5/flash-<job>.log) owner decision: refused commands: t0: s=$SECONDS; bash tools/tests/sim-steps-test.sh > /dev/null 2>&1; echo "exit $? in $((SECONDS - s)) s"; t0: start=$...
