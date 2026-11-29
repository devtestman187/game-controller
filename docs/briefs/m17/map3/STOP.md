STOP 2026-11-29 07:01:37 docs/briefs/m17/map3
cause: tools/review.sh found a FAIL after g1 t1 (see .dart_tool/run-jobs/docs_briefs_m17_map3/run-review.log); nothing of this wave is committed
class: review-fail
repair: run bash tools/review.sh, fix the FAIL lines it prints in the code (never a rule), then restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-11-29 06:44:50 proc-sweep: ORPHAN 59740 flutter_tester 107140s C:/src/flutter/bin/cache/artifacts/engine/windows-x64/flutter_tester.exe --disable-vm-service --enable-checked-mode --ve
  2026-11-29 06:44:50 proc-sweep: proc-sweep: 1 process(es) listed (1 orphaned flutter_tester/dart)
  2026-11-29 06:44:50 run-base 326527cc6c90164979c47621565e913ff03c6ac3
  2026-11-29 06:45:10 phase: preflight
  2026-11-29 06:45:18 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-11-29 06:46:14 phase: worker (preflight took 64s)
  2026-11-29 06:46:15 start g1
  2026-11-29 06:46:40 start t1
  2026-11-29 06:49:59 start c1
  2026-11-29 06:50:00 g1 finished: result 0 (15 turns, 3 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 24/292636/26180/16154
  2026-11-29 06:52:09 t1 finished: result 0 (22 turns, 5 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 36/720527/55859/40833
  2026-11-29 06:54:29 c1 finished: result 5 (13 turns, 4 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 18/314111/53712/33741
  2026-11-29 06:54:29 job c1 parked (result 5); its siblings continue
  2026-11-29 06:54:30 job c1 parked: its files are saved in .dart_tool/run-jobs/docs_briefs_m17_map3/parked-c1.patch and out of the tree (the siblings' check does not see them)
  2026-11-29 06:54:31 phase: tests-first (worker took 497s)
  2026-11-29 06:55:49 tests-first ok: packages/party_host/test/city/art/city_character_test.dart fails on the old code
  2026-11-29 06:56:00 tests-first ok: packages/party_host/test/city/art/city_grid_test.dart fails on the old code
  2026-11-29 06:56:44 phase: check (tests-first took 133s)
  2026-11-29 06:56:51 combined check: skips protocol connection metrics kit look arena puzzle tools (no job's change reaches them)
  2026-11-29 07:01:37 STOPPED: tools/review.sh found a FAIL after g1 t1 (see .dart_tool/run-jobs/docs_briefs_m17_map3/run-review.log); nothing of this wave is committed
