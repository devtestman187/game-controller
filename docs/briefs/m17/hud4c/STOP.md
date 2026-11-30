STOP 2026-11-30 04:57:17 docs/briefs/m17/hud4c
cause: tools/review.sh found a FAIL after a m (see .dart_tool/run-jobs/docs_briefs_m17_hud4c/run-review.log); nothing of this wave is committed
class: review-fail
repair: run bash tools/review.sh, fix the FAIL lines it prints in the code (never a rule), then restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-11-30 04:46:57 checks failed; fetching packages and trying once more
  2026-11-30 04:49:44 STOPPED: checks failed twice on the combined tree after m a
  RESULT: STOPPED: checks failed twice on the combined tree after m a
  2026-11-30 04:50:31 HAND-FIX m: city_marks_test phone pill test pinned center x 672 (Ahem font made the left edge wrong); 1 test, 5 lines
  2026-11-30 04:50:32 RUN_MAX_MIN=75 min (computed backstop of the jobs still to do)
  2026-11-30 04:50:33 start at 57bf9c51 on m17
  2026-11-30 04:50:33 worker: claude
  2026-11-30 04:50:34 proc-sweep: ORPHAN 59740 flutter_tester 186683s C:/src/flutter/bin/cache/artifacts/engine/windows-x64/flutter_tester.exe --disable-vm-service --enable-checked-mode --ve
  2026-11-30 04:50:34 proc-sweep: proc-sweep: 1 process(es) listed (1 orphaned flutter_tester/dart)
  2026-11-30 04:50:34 removed the last stop's STOP.md
  2026-11-30 04:50:40 phase: preflight
  2026-11-30 04:50:47 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-11-30 04:51:02 phase: worker (preflight took 22s)
  2026-11-30 04:51:02 resume a (applied by hand, not committed yet)
  2026-11-30 04:51:03 resume m (applied by hand, not committed yet)
  2026-11-30 04:51:03 phase: tests-first (worker took 1s)
  2026-11-30 04:52:18 tests-first ok: packages/party_host/test/city/city_hud_test.dart fails on the old code
  2026-11-30 04:53:00 phase: check (tests-first took 117s)
  2026-11-30 04:53:11 combined check: skips protocol connection metrics kit look arena puzzle tools (no job's change reaches them)
  2026-11-30 04:57:17 STOPPED: tools/review.sh found a FAIL after a m (see .dart_tool/run-jobs/docs_briefs_m17_hud4c/run-review.log); nothing of this wave is committed
