STOP 2026-11-28 19:17:53 docs/briefs/m17/stop3b
cause: tools/review.sh found a FAIL after rw1 w2g3 f1 (see .dart_tool/run-jobs/docs_briefs_m17_stop3b/run-review.log); nothing of this wave is committed
class: review-fail
repair: run bash tools/review.sh, fix the FAIL lines it prints in the code (never a rule), then restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-11-28 19:01:07 phase: worker (preflight took 22s)
  2026-11-28 19:01:08 skip t1a (already done)
  2026-11-28 19:01:08 skip w2h (already done)
  2026-11-28 19:01:09 skip w2g1 (already done)
  2026-11-28 19:01:24 phase: worker (worker took 17s)
  2026-11-28 19:01:25 skip t1b (already done)
  2026-11-28 19:01:25 skip w2g2 (already done)
  2026-11-28 19:01:25 skip rw0 (already done)
  2026-11-28 19:01:41 phase: worker (worker took 17s)
  2026-11-28 19:01:42 start rw1
  2026-11-28 19:02:07 start w2g3
  2026-11-28 19:08:05 start f1
  2026-11-28 19:08:06 rw1 finished: result 0 (37 turns, 5 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 44/1401838/87553/37828
  2026-11-28 19:08:22 w2g3 finished: result 0 (55 turns, 6 min) model claude-sonnet-5-5, ladder 1, tokens in/read/write/out 50/1440131/77545/27574
  2026-11-28 19:12:04 f1 finished: result 0 (18 turns, 3 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 22/250521/21729/10864
  2026-11-28 19:12:05 phase: tests-first (worker took 624s)
  2026-11-28 19:13:14 tests-first ok: packages/party_host/test/city/stop_kids_test.dart fails on the old code
  2026-11-28 19:14:06 phase: check (tests-first took 121s)
  2026-11-28 19:14:23 combined check: skips protocol connection metrics kit look arena puzzle tools (no job's change reaches them)
  2026-11-28 19:17:53 STOPPED: tools/review.sh found a FAIL after rw1 w2g3 f1 (see .dart_tool/run-jobs/docs_briefs_m17_stop3b/run-review.log); nothing of this wave is committed
