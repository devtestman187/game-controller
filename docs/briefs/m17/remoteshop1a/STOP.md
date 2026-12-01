STOP 2026-11-30 18:25:26 docs/briefs/m17/remoteshop1a
cause: tools/review.sh found a FAIL after j6 j5a j3 (see .dart_tool/run-jobs/docs_briefs_m17_remoteshop1a/run-review.log); nothing of this wave is committed
class: review-fail
repair: run bash tools/review.sh, fix the FAIL lines it prints in the code (never a rule), then restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-11-30 17:46:12 phase: preflight
  2026-11-30 17:46:19 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-11-30 17:46:34 phase: worker (preflight took 22s)
  2026-11-30 17:46:34 skip j1 (already done)
  2026-11-30 17:46:50 phase: worker (worker took 16s)
  2026-11-30 17:46:50 skip j2 (already done)
  2026-11-30 17:46:51 skip j4 (already done)
  2026-11-30 17:47:06 phase: worker (worker took 16s)
  2026-11-30 17:47:07 start j3
  2026-11-30 17:47:33 start j6
  2026-11-30 17:54:37 start j5a
  2026-11-30 17:54:38 j6 finished: result 0 (62 turns, 6 min) model claude-sonnet-5-5, ladder 1, tokens in/read/write/out 58/1728091/78661/26667
  2026-11-30 17:58:48 j5a finished: result 0 (19 turns, 3 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 28/447281/33274/16188
  2026-11-30 18:17:27 j3 finished: result 0 (63 turns, 30 min) model claude-sonnet-5-5, ladder 1, tokens in/read/write/out 72/2041189/70686/30085
  2026-11-30 18:17:28 phase: tests-first (worker took 1822s)
  2026-11-30 18:18:39 tests-first ok: packages/party_host/test/city/stop_lock_hold_test.dart fails on the old code
  2026-11-30 18:18:55 tests-first ok: packages/party_host/test/systest/stop_lock_hold_wire_test.dart fails on the old code
  2026-11-30 18:19:52 phase: check (tests-first took 144s)
  2026-11-30 18:20:10 combined check: skips protocol connection metrics kit look arena puzzle tools (no job's change reaches them)
  2026-11-30 18:25:26 STOPPED: tools/review.sh found a FAIL after j6 j5a j3 (see .dart_tool/run-jobs/docs_briefs_m17_remoteshop1a/run-review.log); nothing of this wave is committed
