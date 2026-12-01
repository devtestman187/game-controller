STOP 2026-11-30 19:00:09 docs/briefs/m17/remoteshop1a
cause: PAUSED after wave 3 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
class: other
repair: read the cause and the lines below, fix the one cause, append "HAND-FIX <job>: ..." to run.log, then restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-11-30 18:28:02 skip j4 (already done)
  2026-11-30 18:28:17 phase: worker (worker took 16s)
  2026-11-30 18:28:18 resume j3 (applied by hand, not committed yet)
  2026-11-30 18:28:19 resume j5a (applied by hand, not committed yet)
  2026-11-30 18:28:19 start j4b
  2026-11-30 18:36:16 j4b finished: result 0 (1 turns, 0 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 4/24842/823/300
  2026-11-30 18:36:16 WARN: j4b logged 1 turns, 0 min but ran 7 min wall: a resumed session's usage row covers its last resume only, its real turns are unknown
  2026-11-30 18:36:17 phase: tests-first (worker took 480s)
  2026-11-30 18:37:28 tests-first ok: packages/party_host/test/city/stop_lock_hold_test.dart fails on the old code
  2026-11-30 18:37:43 tests-first ok: packages/party_host/test/systest/stop_lock_hold_wire_test.dart fails on the old code
  2026-11-30 18:38:18 phase: check (tests-first took 121s)
  2026-11-30 18:38:28 combined check: skips protocol connection metrics kit look arena puzzle (no job's change reaches them)
  2026-11-30 18:49:32 checks failed; fetching packages and trying once more
  2026-11-30 19:00:03 phase: apply (check took 1305s)
  2026-11-30 19:00:03 finding: j3's report has no Summary block in its first 40 lines
  2026-11-30 19:00:04 committed j3: 93daf691 remoteshop1a j3: build stop closes 2 s after every seat is locked
  2026-11-30 19:00:06 committed j5a: d022883e Split score_row and city_night into part files for size
  2026-11-30 19:00:08 committed j4b: 6ad0c718 symbols-guard case 10: Sentry upload step must not ignore failure
  2026-11-30 19:00:08 phase: review (apply took 5s)
  2026-11-30 19:00:09 STOPPED: PAUSED after wave 3 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
