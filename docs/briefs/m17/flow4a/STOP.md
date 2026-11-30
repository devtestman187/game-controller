STOP 2026-11-29 19:06:14 docs/briefs/m17/flow4a
cause: tools/review.sh found a FAIL after e3 e4 f1 (see .dart_tool/run-jobs/docs_briefs_m17_flow4a/run-review.log); nothing of this wave is committed
class: review-fail
repair: run bash tools/review.sh, fix the FAIL lines it prints in the code (never a rule), then restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-11-29 18:48:04 phase: preflight
  2026-11-29 18:48:10 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-11-29 18:48:26 phase: worker (preflight took 22s)
  2026-11-29 18:48:26 skip e1a (already done)
  2026-11-29 18:48:27 skip e1b (already done)
  2026-11-29 18:48:27 skip e2 (already done)
  2026-11-29 18:48:42 phase: worker (worker took 16s)
  2026-11-29 18:48:43 start e3
  2026-11-29 18:49:08 start e4
  2026-11-29 18:54:41 start f1
  2026-11-29 18:54:42 e3 finished: result 0 (42 turns, 5 min) model claude-sonnet-5-5, ladder 1, tokens in/read/write/out 50/1092719/53907/14896
  2026-11-29 18:54:42 e4 finished: result 0 (53 turns, 5 min) model claude-sonnet-5-5, ladder 1, tokens in/read/write/out 66/1275549/46776/16304
  2026-11-29 18:58:21 f1 finished: result 0 (28 turns, 3 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 38/600766/38279/16321
  2026-11-29 18:58:21 phase: tests-first (worker took 579s)
  2026-11-29 18:59:37 tests-first: packages/party_host/test/city/city_stop_no_stop_test.dart passes on the old code, exempt by its brief
  2026-11-29 18:59:42 tests-first ok: packages/party_host/test/gate_banner_test.dart fails on the old code
  2026-11-29 18:59:48 tests-first ok: packages/party_host/test/last_round_beat_test.dart fails on the old code
  2026-11-29 19:00:37 phase: check (tests-first took 136s)
  2026-11-29 19:01:03 combined check: skips protocol connection metrics kit look arena puzzle tools (no job's change reaches them)
  2026-11-29 19:06:13 STOPPED: tools/review.sh found a FAIL after e3 e4 f1 (see .dart_tool/run-jobs/docs_briefs_m17_flow4a/run-review.log); nothing of this wave is committed
