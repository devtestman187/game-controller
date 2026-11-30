STOP 2026-11-29 22:06:32 docs/briefs/m17/flow4b
cause: tools/review.sh found a FAIL after s2 s1 s3 (see .dart_tool/run-jobs/docs_briefs_m17_flow4b/run-review.log); nothing of this wave is committed
class: review-fail
repair: run bash tools/review.sh, fix the FAIL lines it prints in the code (never a rule), then restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-11-29 21:40:53 proc-sweep: ORPHAN 59740 flutter_tester 160903s C:/src/flutter/bin/cache/artifacts/engine/windows-x64/flutter_tester.exe --disable-vm-service --enable-checked-mode --ve
  2026-11-29 21:40:54 proc-sweep: proc-sweep: 1 process(es) listed (1 orphaned flutter_tester/dart)
  2026-11-29 21:40:54 run-base 30a62b0975f3d905ea5965fd76e680f2eab2730c
  2026-11-29 21:41:20 phase: preflight
  2026-11-29 21:41:27 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-11-29 21:41:42 phase: worker (preflight took 22s)
  2026-11-29 21:41:43 start s1
  2026-11-29 21:42:08 start s2
  2026-11-29 21:46:55 start s3
  2026-11-29 21:46:56 s2 finished: result 0 (22 turns, 4 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 26/387820/31329/14901
  2026-11-29 21:48:01 s1 finished: result 0 (43 turns, 6 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 48/1386154/78723/44227
  2026-11-29 21:58:33 s3 finished: result 0 (116 turns, 11 min) model claude-sonnet-5-5, ladder 1, tokens in/read/write/out 130/4539629/115282/51750
  2026-11-29 21:59:36 WARN: job s3 used 116 turns, over its cap of 80 (its own checks passed; accepted)
  2026-11-29 21:59:36 phase: tests-first (worker took 1074s)
  2026-11-29 22:00:44 tests-first ok: packages/party_host/test/city/stop_reveal_steps_test.dart fails on the old code
  2026-11-29 22:00:59 tests-first ok: packages/party_host/test/local_road_strip_test.dart fails on the old code
  2026-11-29 22:01:16 tests-first ok: packages/party_host/test/night_scoreboard_escape_beat_test.dart fails on the old code
  2026-11-29 22:02:20 phase: check (tests-first took 164s)
  2026-11-29 22:02:42 combined check: skips protocol connection metrics kit look arena puzzle tools (no job's change reaches them)
  2026-11-29 22:06:32 STOPPED: tools/review.sh found a FAIL after s2 s1 s3 (see .dart_tool/run-jobs/docs_briefs_m17_flow4b/run-review.log); nothing of this wave is committed
