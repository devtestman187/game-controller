STOP 2026-11-28 16:55:50 docs/briefs/m17/stop3a
cause: PAUSED after wave 4 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
class: other
repair: read the cause and the lines below, fix the one cause, append "HAND-FIX <job>: ..." to run.log, then restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-11-28 16:43:27 phase: worker (worker took 17s)
  2026-11-28 16:43:27 skip w2a (already done)
  2026-11-28 16:43:28 skip w2e (already done)
  2026-11-28 16:43:43 phase: worker (worker took 16s)
  2026-11-28 16:43:44 start w2f
  2026-11-28 16:44:10 start w2g
  2026-11-28 16:48:20 start w2h
  2026-11-28 16:48:22 w2f finished: result 0 (23 turns, 4 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 34/520518/36049/14795
  2026-11-28 16:49:46 w2g finished: result 0 (54 turns, 5 min) model claude-sonnet-5-5, ladder 1, tokens in/read/write/out 58/1062905/42820/19773
  2026-11-28 16:51:55 w2h finished: result 0 (16 turns, 3 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 24/271292/22335/11633
  2026-11-28 16:51:56 phase: tests-first (worker took 493s)
  2026-11-28 16:52:13 phase: check (tests-first took 17s)
  2026-11-28 16:52:23 combined check: skips protocol connection metrics kit look arena puzzle tools (no job's change reaches them)
  2026-11-28 16:55:44 phase: apply (check took 211s)
  2026-11-28 16:55:45 committed w2f: 8985c1ce Quick night clears a stale City save; test the team filter and snapshot
  2026-11-28 16:55:46 finding: w2g's report has no Summary block in its first 40 lines
  2026-11-28 16:55:47 committed w2g: 72278c9e stop3a: close StopController.changes, StopRounds, fake-clock tests
  2026-11-28 16:55:49 committed w2h: 78be7252 Test stop view floor at 0.4 scale and scroll the seat list
  2026-11-28 16:55:49 phase: review (apply took 5s)
  2026-11-28 16:55:50 STOPPED: PAUSED after wave 4 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
