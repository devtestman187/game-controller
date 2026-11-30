STOP 2026-11-30 17:24:13 docs/briefs/m17/remoteshop1a
cause: tools/review.sh found a FAIL after j2 j4 j5 (see .dart_tool/run-jobs/docs_briefs_m17_remoteshop1a/run-review.log); nothing of this wave is committed
class: review-fail
repair: run bash tools/review.sh, fix the FAIL lines it prints in the code (never a rule), then restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-11-30 17:20:10 STOPPED: checks failed twice on the combined tree after j2 j4 j5
  RESULT: STOPPED: checks failed twice on the combined tree after j2 j4 j5
  2026-11-30 17:21:18 RUN_MAX_MIN=275 min (computed backstop of the jobs still to do)
  2026-11-30 17:21:19 start at bc308847 on m17
  2026-11-30 17:21:19 worker: claude
  2026-11-30 17:21:20 proc-sweep: ORPHAN 59740 flutter_tester 231730s C:/src/flutter/bin/cache/artifacts/engine/windows-x64/flutter_tester.exe --disable-vm-service --enable-checked-mode --ve
  2026-11-30 17:21:20 proc-sweep: proc-sweep: 1 process(es) listed (1 orphaned flutter_tester/dart)
  2026-11-30 17:21:20 removed the last stop's STOP.md
  2026-11-30 17:21:45 phase: preflight
  2026-11-30 17:21:52 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-11-30 17:22:08 phase: worker (preflight took 23s)
  2026-11-30 17:22:08 skip j1 (already done)
  2026-11-30 17:22:23 phase: worker (worker took 15s)
  2026-11-30 17:22:24 resume j2 (applied by hand, not committed yet)
  2026-11-30 17:22:25 resume j4 (applied by hand, not committed yet)
  2026-11-30 17:22:26 resume j5 (applied by hand, not committed yet)
  2026-11-30 17:22:26 phase: tests-first (worker took 3s)
  2026-11-30 17:23:02 phase: check (tests-first took 36s)
  2026-11-30 17:23:31 combined check: skips protocol metrics look tools (no job's change reaches them)
  2026-11-30 17:24:13 STOPPED: tools/review.sh found a FAIL after j2 j4 j5 (see .dart_tool/run-jobs/docs_briefs_m17_remoteshop1a/run-review.log); nothing of this wave is committed
