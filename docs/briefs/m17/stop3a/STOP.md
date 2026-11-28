STOP 2026-11-28 16:15:22 docs/briefs/m17/stop3a
cause: PAUSED after wave 2 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
class: other
repair: read the cause and the lines below, fix the one cause, append "HAND-FIX <job>: ..." to run.log, then restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-11-28 15:58:03 skip w2b (already done)
  2026-11-28 15:58:19 phase: worker (worker took 17s)
  2026-11-28 15:58:19 start w2i
  2026-11-28 15:58:45 start w2c
  2026-11-28 16:03:26 start w2d
  2026-11-28 16:03:27 w2i finished: result 0 (34 turns, 4 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 38/773279/48041/23922
  2026-11-28 16:03:44 w2c finished: result 0 (30 turns, 4 min) model claude-sonnet-5-5, ladder 1, tokens in/read/write/out 40/687224/48630/12865
  2026-11-28 16:08:19 w2d finished: result 0 (40 turns, 4 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 50/1068339/57186/31818
  2026-11-28 16:08:20 phase: tests-first (worker took 601s)
  2026-11-28 16:09:31 tests-first ok: packages/party_host/test/city/city_night_build_test.dart fails on the old code
  2026-11-28 16:09:46 tests-first ok: packages/party_host/test/city/city_night_provider_test.dart fails on the old code
  2026-11-28 16:10:02 tests-first ok: packages/party_host/test/city/stop_view_test.dart fails on the old code
  2026-11-28 16:11:15 phase: check (tests-first took 175s)
  2026-11-28 16:11:39 combined check: skips protocol connection metrics kit look arena puzzle tools (no job's change reaches them)
  2026-11-28 16:15:16 phase: apply (check took 241s)
  2026-11-28 16:15:18 committed w2i: bed52457 Track each road's built tiles on the City night
  2026-11-28 16:15:19 committed w2c: 7345ec39 stop3a: CityStopView, the TV stop screen body
  2026-11-28 16:15:21 committed w2d: 4388124b Start the City Rush night with the party night
  2026-11-28 16:15:21 phase: review (apply took 5s)
  2026-11-28 16:15:22 STOPPED: PAUSED after wave 2 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
