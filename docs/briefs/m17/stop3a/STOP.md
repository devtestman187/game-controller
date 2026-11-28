STOP 2026-11-28 17:13:58 docs/briefs/m17/stop3a
cause: tools/review.sh found a FAIL after w2j w2m (see .dart_tool/run-jobs/docs_briefs_m17_stop3a/run-review.log); nothing of this wave is committed
class: review-fail
repair: run bash tools/review.sh, fix the FAIL lines it prints in the code (never a rule), then restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-11-28 17:00:33 skip w2i (already done)
  2026-11-28 17:00:34 skip w2c (already done)
  2026-11-28 17:00:34 skip w2d (already done)
  2026-11-28 17:00:50 phase: worker (worker took 17s)
  2026-11-28 17:00:50 skip w2a (already done)
  2026-11-28 17:00:51 skip w2e (already done)
  2026-11-28 17:01:06 phase: worker (worker took 16s)
  2026-11-28 17:01:06 skip w2f (already done)
  2026-11-28 17:01:07 skip w2g (already done)
  2026-11-28 17:01:07 skip w2h (already done)
  2026-11-28 17:01:23 phase: worker (worker took 17s)
  2026-11-28 17:01:23 start w2m
  2026-11-28 17:01:49 start w2j
  2026-11-28 17:05:03 w2j finished: result 0 (29 turns, 2 min) model claude-sonnet-5-5, ladder 1, tokens in/read/write/out 24/316533/31132/8726
  2026-11-28 17:07:48 w2m finished: result 0 (67 turns, 6 min) model claude-sonnet-5-5, ladder 1, tokens in/read/write/out 68/1811935/71460/25258
  2026-11-28 17:07:49 phase: tests-first (worker took 386s)
  2026-11-28 17:09:04 tests-first ok: packages/party_host/test/city/city_stop_mount_test.dart fails on the old code
  2026-11-28 17:09:49 phase: check (tests-first took 120s)
  2026-11-28 17:10:09 combined check: skips protocol connection metrics kit look arena puzzle tools (no job's change reaches them)
  2026-11-28 17:13:58 STOPPED: tools/review.sh found a FAIL after w2j w2m (see .dart_tool/run-jobs/docs_briefs_m17_stop3a/run-review.log); nothing of this wave is committed
