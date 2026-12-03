STOP 2026-12-03 10:19:47 docs/briefs/m17/rec1
cause: PAUSED after wave 1 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
class: other
repair: read the cause and the lines below, fix the one cause, append "HAND-FIX <job>: ..." to run.log, then restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-12-03 10:13:51 RUN_MAX_MIN=269 min (computed backstop of the jobs still to do)
  2026-12-03 10:13:51 start at 424e772c on m17
  2026-12-03 10:13:51 worker: claude
  2026-12-03 10:13:51 refusals guard: park (guards1)
  2026-12-03 10:13:53 proc-sweep: proc-sweep: 0 process(es) listed (0 orphaned flutter_tester/dart)
  2026-12-03 10:13:53 run-base 424e772ca139ac6e3c93d16d4c17663929f8acb9
  2026-12-03 10:14:10 phase: preflight
  2026-12-03 10:14:17 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-12-03 10:14:18 REFUSAL UNKNOWN preflight: no worker log line
  2026-12-03 10:15:39 phase: worker (preflight took 89s)
  2026-12-03 10:15:40 start c1
  2026-12-03 10:19:01 c1 finished: result 0 (13 turns, 3 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 22/411680/46741/33647
  2026-12-03 10:19:03 phase: tests-first (worker took 204s)
  2026-12-03 10:19:04 phase: check (tests-first took 1s)
  2026-12-03 10:19:06 combined check: skips protocol connection metrics kit look arena puzzle host phone tv (no job's change reaches them)
  2026-12-03 10:19:06 selftest scope: only commit-record-test.sh (the changed tools/ files and the tests that name them)
  2026-12-03 10:19:43 phase: apply (check took 39s)
  2026-12-03 10:19:45 committed c1: 2035f88e rec1 c1: add tools/commit-record.sh and its test
  2026-12-03 10:19:45 phase: review (apply took 2s)
  2026-12-03 10:19:47 STOPPED: PAUSED after wave 1 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
