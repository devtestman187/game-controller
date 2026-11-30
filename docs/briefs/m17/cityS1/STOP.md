STOP 2026-11-30 08:43:18 docs/briefs/m17/cityS1
cause: PAUSED after wave 1 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
class: other
repair: read the cause and the lines below, fix the one cause, append "HAND-FIX <job>: ..." to run.log, then restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-11-30 08:31:54 RUN_MAX_MIN=313 min (computed backstop of the jobs still to do)
  2026-11-30 08:31:54 start at 8eeca5e5 on m17
  2026-11-30 08:31:54 worker: claude
  2026-11-30 08:31:55 proc-sweep: ORPHAN 59740 flutter_tester 199965s C:/src/flutter/bin/cache/artifacts/engine/windows-x64/flutter_tester.exe --disable-vm-service --enable-checked-mode --ve
  2026-11-30 08:31:55 proc-sweep: proc-sweep: 1 process(es) listed (1 orphaned flutter_tester/dart)
  2026-11-30 08:31:56 run-base 8eeca5e513520376bd0d7b1bea63b53a72ebca1c
  2026-11-30 08:32:05 phase: preflight
  2026-11-30 08:32:12 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-11-30 08:32:27 phase: worker (preflight took 22s)
  2026-11-30 08:32:27 start rig
  2026-11-30 08:37:19 rig finished: result 0 (27 turns, 4 min) model claude-sonnet-5-5, ladder 1, tokens in/read/write/out 40/695060/48156/13422
  2026-11-30 08:37:20 phase: tests-first (worker took 293s)
  2026-11-30 08:38:35 tests-first ok: packages/party_host/test/systest/remote_stop_pick_test.dart fails on the old code
  2026-11-30 08:39:06 phase: check (tests-first took 106s)
  2026-11-30 08:39:09 combined check: skips protocol connection metrics kit look arena puzzle tools (no job's change reaches them)
  2026-11-30 08:43:14 phase: apply (check took 248s)
  2026-11-30 08:43:15 finding: rig's report has no Summary block in its first 40 lines
  2026-11-30 08:43:16 committed rig: 1fcdaf69 cityS1: CityRig and remote stop pick system test
  2026-11-30 08:43:16 phase: review (apply took 2s)
  2026-11-30 08:43:17 STOPPED: PAUSED after wave 1 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
