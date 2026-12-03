STOP 2026-12-03 13:59:04 docs/briefs/m17/rec1
cause: PAUSED after wave 3 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
class: other
repair: read the cause and the lines below, fix the one cause, append "HAND-FIX <job>: ..." to run.log, then restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-12-03 13:40:39 phase: preflight
  2026-12-03 13:40:46 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-12-03 13:40:46 REFUSAL UNKNOWN preflight: no worker log line
  2026-12-03 13:41:02 phase: worker (preflight took 23s)
  2026-12-03 13:41:02 skip c1 (already done)
  2026-12-03 13:41:18 phase: worker (worker took 16s)
  2026-12-03 13:41:18 skip c2 (already done)
  2026-12-03 13:41:34 phase: worker (worker took 16s)
  2026-12-03 13:41:34 resume f1 (applied by hand, not committed yet)
  2026-12-03 13:41:35 start f2
  2026-12-03 13:48:47 f2 finished: result 0 (19 turns, 7 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 22/225836/18576/6452
  2026-12-03 13:48:49 phase: tests-first (worker took 435s)
  2026-12-03 13:48:50 phase: check (tests-first took 1s)
  2026-12-03 13:48:52 combined check: skips protocol connection metrics kit look arena puzzle host phone tv (no job's change reaches them)
  2026-12-03 13:48:52 selftest scope: every script (a changed file is run-wire-lib.sh)
  2026-12-03 13:58:58 phase: apply (check took 608s)
  2026-12-03 13:59:00 committed f1: b8b4afdd Give the runner fixtures the commit-record stub
  2026-12-03 13:59:02 committed f2: bfe47d2e Give the wave and worker-switch fixtures a commit-record stub
  2026-12-03 13:59:02 phase: review (apply took 4s)
  2026-12-03 13:59:04 STOPPED: PAUSED after wave 3 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
