STOP 2026-12-01 12:40:51 docs/briefs/m17/guards1
cause: PAUSED after wave 5 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
class: other
repair: read the cause and the lines below, fix the one cause, append "HAND-FIX <job>: ..." to run.log, then restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-12-01 12:24:19 phase: worker (worker took 17s)
  2026-12-01 12:24:19 skip f3 (already done)
  2026-12-01 12:24:34 phase: worker (worker took 15s)
  2026-12-01 12:24:35 skip f4 (already done)
  2026-12-01 12:24:50 phase: worker (worker took 16s)
  2026-12-01 12:24:51 start x1
  2026-12-01 12:25:18 start g2a
  2026-12-01 12:25:44 start g2b
  2026-12-01 12:27:49 g2a finished: result 0 (16 turns, 2 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 22/340318/35816/16667
  2026-12-01 12:29:28 x1 finished: result 0 (19 turns, 4 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 22/241246/19163/8840
  2026-12-01 12:32:08 g2b finished: result 0 (25 turns, 6 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 32/577105/46149/25113
  2026-12-01 12:32:08 phase: tests-first (worker took 438s)
  2026-12-01 12:32:09 phase: check (tests-first took 1s)
  2026-12-01 12:32:13 combined check: skips protocol connection metrics kit look arena puzzle host phone tv (no job's change reaches them)
  2026-12-01 12:40:45 phase: apply (check took 516s)
  2026-12-01 12:40:47 committed g2a: b4e9e91e guards1 g2a: tools/run-refusals.sh and its test, copied from try 3
  2026-12-01 12:40:48 committed x1: 8c520942 refusals: nested xargs xargs gets the same checks as xargs
  2026-12-01 12:40:50 committed g2b: 7503e143 verify-batch: refusals and handcommit checks (guards1 g2b)
  2026-12-01 12:40:50 phase: review (apply took 5s)
  2026-12-01 12:40:51 STOPPED: PAUSED after wave 5 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
