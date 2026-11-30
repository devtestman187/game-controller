STOP 2026-11-29 22:58:38 docs/briefs/m17/flow4b
cause: tools/review.sh found a FAIL after s4 s5 f1 (see .dart_tool/run-jobs/docs_briefs_m17_flow4b/run-review.log); nothing of this wave is committed
class: review-fail
repair: run bash tools/review.sh, fix the FAIL lines it prints in the code (never a rule), then restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-11-29 22:51:21 start at 952121cb on m17
  2026-11-29 22:51:21 worker: claude
  2026-11-29 22:51:22 proc-sweep: ORPHAN 59740 flutter_tester 165132s C:/src/flutter/bin/cache/artifacts/engine/windows-x64/flutter_tester.exe --disable-vm-service --enable-checked-mode --ve
  2026-11-29 22:51:22 proc-sweep: proc-sweep: 1 process(es) listed (1 orphaned flutter_tester/dart)
  2026-11-29 22:51:22 removed the last stop's STOP.md
  2026-11-29 22:51:38 phase: preflight
  2026-11-29 22:51:44 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-11-29 22:52:00 phase: worker (preflight took 22s)
  2026-11-29 22:52:00 skip s1 (already done)
  2026-11-29 22:52:01 skip s2 (already done)
  2026-11-29 22:52:01 skip s3 (already done)
  2026-11-29 22:52:17 phase: worker (worker took 17s)
  2026-11-29 22:52:17 resume s4 (applied by hand, not committed yet)
  2026-11-29 22:52:18 resume s5 (applied by hand, not committed yet)
  2026-11-29 22:52:18 resume f1 (applied by hand, not committed yet)
  2026-11-29 22:52:19 phase: tests-first (worker took 2s)
  2026-11-29 22:53:35 tests-first ok: packages/party_host/test/city/stop_reveal_map_test.dart fails on the old code
  2026-11-29 22:54:09 phase: check (tests-first took 110s)
  2026-11-29 22:54:30 combined check: skips protocol connection metrics kit look arena puzzle tools (no job's change reaches them)
  2026-11-29 22:58:38 STOPPED: tools/review.sh found a FAIL after s4 s5 f1 (see .dart_tool/run-jobs/docs_briefs_m17_flow4b/run-review.log); nothing of this wave is committed
