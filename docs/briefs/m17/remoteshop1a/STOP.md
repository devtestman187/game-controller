STOP 2026-11-30 19:23:00 docs/briefs/m17/remoteshop1a
cause: tools/review.sh found a FAIL after j5 j6 (see .dart_tool/run-jobs/docs_briefs_m17_remoteshop1a/run-review.log); nothing of this wave is committed
class: review-fail
repair: run bash tools/review.sh, fix the FAIL lines it prints in the code (never a rule), then restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-11-30 19:06:40 phase: worker (preflight took 22s)
  2026-11-30 19:06:40 skip j1 (already done)
  2026-11-30 19:06:56 phase: worker (worker took 16s)
  2026-11-30 19:06:56 skip j2 (already done)
  2026-11-30 19:06:57 skip j4 (already done)
  2026-11-30 19:07:12 phase: worker (worker took 16s)
  2026-11-30 19:07:13 skip j3 (already done)
  2026-11-30 19:07:13 skip j5a (already done)
  2026-11-30 19:07:13 skip j4b (already done)
  2026-11-30 19:07:29 phase: worker (worker took 17s)
  2026-11-30 19:07:29 start j5
  2026-11-30 19:07:55 start j6
  2026-11-30 19:12:13 j5 finished: result 0 (58 turns, 4 min) model claude-sonnet-5-5, ladder 1, tokens in/read/write/out 48/1002002/58495/18519
  2026-11-30 19:14:17 j6 finished: result 0 (50 turns, 6 min) model claude-sonnet-5-5, ladder 1, tokens in/read/write/out 52/1273411/64088/21952
  2026-11-30 19:14:18 phase: tests-first (worker took 409s)
  2026-11-30 19:15:33 tests-first ok: packages/party_host/test/city/stop_gate_reveal_test.dart fails on the old code
  2026-11-30 19:15:49 tests-first ok: packages/party_host/test/city/stop_view_gate_test.dart fails on the old code
  2026-11-30 19:17:13 phase: check (tests-first took 175s)
  2026-11-30 19:17:55 combined check: skips protocol connection metrics kit look arena puzzle tools (no job's change reaches them)
  2026-11-30 19:23:00 STOPPED: tools/review.sh found a FAIL after j5 j6 (see .dart_tool/run-jobs/docs_briefs_m17_remoteshop1a/run-review.log); nothing of this wave is committed
