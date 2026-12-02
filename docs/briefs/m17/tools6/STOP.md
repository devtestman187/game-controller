STOP 2026-12-01 20:48:29 docs/briefs/m17/tools6
cause: PAUSED after wave 2 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
class: other
repair: read the cause and the lines below, fix the one cause, append "HAND-FIX <job>: ..." to run.log, then restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-12-01 20:19:45 skip k2 (already done)
  2026-12-01 20:19:45 skip k3 (already done)
  2026-12-01 20:20:00 phase: worker (worker took 16s)
  2026-12-01 20:20:01 start k1
  2026-12-01 20:20:27 start k5
  2026-12-01 20:20:54 start k6
  2026-12-01 20:23:42 k6 finished: result 0 (20 turns, 2 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 22/406134/41079/20796
  2026-12-01 20:24:34 k1 finished: result 0 (24 turns, 4 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 32/792304/59426/24353
  2026-12-01 20:26:37 k5 finished: result 0 (23 turns, 6 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 28/637436/58521/35023
  2026-12-01 20:26:39 phase: tests-first (worker took 399s)
  2026-12-01 20:26:40 phase: check (tests-first took 1s)
  2026-12-01 20:26:42 combined check: the tools suite runs (a job changed a file under tools/)
  2026-12-01 20:39:17 checks failed; fetching packages and trying once more
  2026-12-01 20:48:23 phase: apply (check took 1303s)
  2026-12-01 20:48:24 committed k6: 701782d9 Quote FAIL and TIMEOUT lines in STOP.md repair notes
  2026-12-01 20:48:24 finding: k1's report has no Summary block in its first 40 lines
  2026-12-01 20:48:26 committed k1: 4c53019f runner: a limit- or idle-killed job gets a killed REFUSALS.md row
  2026-12-01 20:48:28 committed k5: 353f676a verify-batch: last REFUSALS row per job counts, killed rows need an owner
  2026-12-01 20:48:28 phase: review (apply took 5s)
  2026-12-01 20:48:29 STOPPED: PAUSED after wave 2 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
