STOP 2026-11-28 18:30:31 docs/briefs/m17/stop3b
cause: PAUSED after wave 1 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
class: other
repair: read the cause and the lines below, fix the one cause, append "HAND-FIX <job>: ..." to run.log, then restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-11-28 18:15:40 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-11-28 18:15:55 phase: worker (preflight took 21s)
  2026-11-28 18:15:56 start t1a
  2026-11-28 18:16:21 start w2h
  2026-11-28 18:18:49 start w2g1
  2026-11-28 18:18:50 t1a finished: result 0 (17 turns, 2 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 22/265244/22462/8445
  2026-11-28 18:22:28 w2g1 finished: result 0 (22 turns, 3 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 28/543273/44814/19977
  2026-11-28 18:23:56 w2h finished: result 0 (78 turns, 7 min) model claude-sonnet-5-5, ladder 1, tokens in/read/write/out 92/2368400/63421/22612
  2026-11-28 18:23:57 phase: tests-first (worker took 482s)
  2026-11-28 18:24:09 tests-first ok: packages/connection/test/choice_round_local_test.dart fails on the old code
  2026-11-28 18:25:20 tests-first ok: packages/party_host/test/puzzle_night_pause_test.dart fails on the old code
  2026-11-28 18:25:54 phase: check (tests-first took 117s)
  2026-11-28 18:26:06 combined check: skips protocol metrics look tools (no job's change reaches them)
  2026-11-28 18:30:24 phase: apply (check took 270s)
  2026-11-28 18:30:26 committed t1a: 339de0d3 Add an explicit per-round team flag to RoundResult
  2026-11-28 18:30:27 committed w2g1: 55c48210 stop3b w2g1: ChoiceRound can hold local players
  2026-11-28 18:30:28 finding: w2h's report has no Summary block in its first 40 lines
  2026-11-28 18:30:29 committed w2h: 09de3c04 stop3b w2h: night pause stops the puzzle round and present fuse
  2026-11-28 18:30:29 phase: review (apply took 5s)
  2026-11-28 18:30:30 STOPPED: PAUSED after wave 1 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
