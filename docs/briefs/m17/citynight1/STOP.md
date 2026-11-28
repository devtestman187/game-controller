STOP 2026-11-28 10:49:20 docs/briefs/m17/citynight1
cause: PAUSED after wave 2 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
class: other
repair: read the cause and the lines below, fix the one cause, append "HAND-FIX <job>: ..." to run.log, then restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-11-28 10:37:57 removed the last stop's STOP.md
  2026-11-28 10:38:06 phase: preflight
  2026-11-28 10:38:12 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-11-28 10:38:28 phase: worker (preflight took 22s)
  2026-11-28 10:38:28 skip g3w (already done)
  2026-11-28 10:38:29 skip g3x (already done)
  2026-11-28 10:38:44 phase: worker (worker took 16s)
  2026-11-28 10:38:45 start k5b
  2026-11-28 10:39:11 start g3y
  2026-11-28 10:42:18 k5b finished: result 0 (24 turns, 3 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 38/568944/32295/14063
  2026-11-28 10:44:02 g3y finished: result 0 (30 turns, 4 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 34/777527/61540/36782
  2026-11-28 10:44:02 phase: tests-first (worker took 318s)
  2026-11-28 10:45:10 tests-first ok: packages/party_host/test/city/city_night_save_test.dart fails on the old code
  2026-11-28 10:45:42 phase: check (tests-first took 100s)
  2026-11-28 10:45:50 combined check: skips protocol connection metrics kit look arena puzzle tools (no job's change reaches them)
  2026-11-28 10:49:16 phase: apply (check took 214s)
  2026-11-28 10:49:17 committed k5b: a45f5c6d Subject: city: cityNightFor starts a City Rush night, Kids without Roadworks or gate
  2026-11-28 10:49:19 committed g3y: eaa18672 City night saved and restored: late join at the slowest position, absent tokens hold
  2026-11-28 10:49:19 phase: review (apply took 3s)
  2026-11-28 10:49:20 STOPPED: PAUSED after wave 2 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
