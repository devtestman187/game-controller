STOP 2026-11-29 23:42:06 docs/briefs/m17/flow4b
cause: PAUSED after wave 3 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
class: other
repair: read the cause and the lines below, fix the one cause, append "HAND-FIX <job>: ..." to run.log, then restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-11-29 23:25:24 skip s2 (already done)
  2026-11-29 23:25:25 skip s3 (already done)
  2026-11-29 23:25:40 phase: worker (worker took 17s)
  2026-11-29 23:25:41 skip s4 (already done)
  2026-11-29 23:25:41 skip s5 (already done)
  2026-11-29 23:25:41 skip f1 (already done)
  2026-11-29 23:25:57 phase: worker (worker took 17s)
  2026-11-29 23:25:57 start f3
  2026-11-29 23:26:23 start f4
  2026-11-29 23:30:36 f4 finished: result 0 (26 turns, 4 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 36/549292/32411/14983
  2026-11-29 23:36:07 f3 finished: result 0 (87 turns, 10 min) model claude-sonnet-5-5, ladder 1, tokens in/read/write/out 100/3255140/89415/41971
  2026-11-29 23:37:16 WARN: job f3 used 87 turns, over its cap of 80 (its own checks passed; accepted)
  2026-11-29 23:37:16 phase: tests-first (worker took 679s)
  2026-11-29 23:37:41 phase: check (tests-first took 25s)
  2026-11-29 23:37:59 combined check: skips protocol connection metrics kit look arena puzzle tools (no job's change reaches them)
  2026-11-29 23:42:02 phase: apply (check took 261s)
  2026-11-29 23:42:03 committed f4: ca9b93ba Shop: Road is finished before Need Bolts when no tile is left
  2026-11-29 23:42:05 committed f3: 5cdbd4bb flow4b f3: every seat row visible at 4 to 8 seats, compact banner
  2026-11-29 23:42:05 phase: review (apply took 3s)
  2026-11-29 23:42:06 STOPPED: PAUSED after wave 3 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
