STOP 2026-12-01 08:52:12 docs/briefs/m17/guards1
cause: PAUSED after wave 4 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
class: other
repair: read the cause and the lines below, fix the one cause, append "HAND-FIX <job>: ..." to run.log, then restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-12-01 08:35:29 phase: preflight
  2026-12-01 08:35:37 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-12-01 08:35:57 phase: worker (preflight took 28s)
  2026-12-01 08:35:58 skip g1 (already done)
  2026-12-01 08:35:58 skip g3 (already done)
  2026-12-01 08:36:19 phase: worker (worker took 22s)
  2026-12-01 08:36:19 skip f1 (already done)
  2026-12-01 08:36:20 skip f2 (already done)
  2026-12-01 08:36:40 phase: worker (worker took 21s)
  2026-12-01 08:36:41 skip f3 (already done)
  2026-12-01 08:37:02 phase: worker (worker took 22s)
  2026-12-01 08:37:03 start f4
  2026-12-01 08:43:44 f4 finished: result 0 (32 turns, 6 min) model claude-haiku-5-5, ladder 2, tokens in/read/write/out 46/963389/56593/37829
  2026-12-01 08:43:44 phase: tests-first (worker took 402s)
  2026-12-01 08:43:45 phase: check (tests-first took 1s)
  2026-12-01 08:43:52 combined check: skips protocol connection metrics kit look arena puzzle host phone tv (no job's change reaches them)
  2026-12-01 08:52:09 phase: apply (check took 504s)
  2026-12-01 08:52:10 committed f4: 5b128de3 refusals: fail closed on the four wave 3 holes
  2026-12-01 08:52:10 phase: review (apply took 1s)
  2026-12-01 08:52:11 STOPPED: PAUSED after wave 4 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
