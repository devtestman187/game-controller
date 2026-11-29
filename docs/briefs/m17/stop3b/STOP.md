STOP 2026-11-28 18:53:45 docs/briefs/m17/stop3b
cause: PAUSED after wave 2 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
class: other
repair: read the cause and the lines below, fix the one cause, append "HAND-FIX <job>: ..." to run.log, then restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-11-28 18:38:33 skip t1a (already done)
  2026-11-28 18:38:34 skip w2h (already done)
  2026-11-28 18:38:34 skip w2g1 (already done)
  2026-11-28 18:38:50 phase: worker (worker took 17s)
  2026-11-28 18:38:50 start t1b
  2026-11-28 18:39:16 start w2g2
  2026-11-28 18:44:08 start rw0
  2026-11-28 18:44:09 w2g2 finished: result 0 (21 turns, 4 min) model claude-sonnet-5-5, ladder 1, tokens in/read/write/out 32/426522/31242/13320
  2026-11-28 18:46:21 t1b finished: result 0 (36 turns, 7 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 48/1287712/74447/39111
  2026-11-28 18:47:14 rw0 finished: result 0 (16 turns, 2 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 24/271102/20028/9056
  2026-11-28 18:47:14 phase: tests-first (worker took 504s)
  2026-11-28 18:48:46 tests-first ok: packages/party_host/test/local_shop_panel_test.dart fails on the old code
  2026-11-28 18:49:41 phase: check (tests-first took 147s)
  2026-11-28 18:49:59 combined check: skips protocol connection metrics kit look arena puzzle tools (no job's change reaches them)
  2026-11-28 18:53:39 phase: apply (check took 238s)
  2026-11-28 18:53:41 committed w2g2: 05950590 stop3b w2g2: LocalShopPanel for the host phone's own shop
  2026-11-28 18:53:42 committed t1b: 1df7bc4d City Rush: rank solo rounds by points, pay drawn team rounds 2
  2026-11-28 18:53:44 committed rw0: 291f5721 Add Roadworks contracts: id, StopReveal.roadCrew, listsChoices
  2026-11-28 18:53:44 phase: review (apply took 5s)
  2026-11-28 18:53:45 STOPPED: PAUSED after wave 2 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
