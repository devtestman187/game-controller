STOP 2026-11-28 10:53:17 docs/briefs/m17/citynight1
cause: brief gate: brief-check failed: FAIL changes f1: CityNight.start is used in packages/party_host/lib/src/city/night_adapter.dart, which no job of wave 3 or earlier allows
class: other
repair: read the cause and the lines below, fix the one cause, append "HAND-FIX <job>: ..." to run.log, then restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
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
  2026-11-28 10:52:39 reviewed wave2: 9 finding(s)
  RESULT: STOPPED: PAUSED after wave 2 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
  2026-11-28 10:53:10 RUN_MAX_MIN=63 min (computed backstop of the jobs still to do)
  2026-11-28 10:53:10 start at cc786433 on m17
  2026-11-28 10:53:10 worker: claude
  2026-11-28 10:53:11 proc-sweep: ORPHAN 59740 flutter_tester 35641s C:/src/flutter/bin/cache/artifacts/engine/windows-x64/flutter_tester.exe --disable-vm-service --enable-checked-mode --ve
  2026-11-28 10:53:11 proc-sweep: proc-sweep: 1 process(es) listed (1 orphaned flutter_tester/dart)
  2026-11-28 10:53:11 removed the last stop's STOP.md
  2026-11-28 10:53:16 STOPPED: brief gate: brief-check failed: FAIL changes f1: CityNight.start is used in packages/party_host/lib/src/city/night_adapter.dart, which no job of wave 3 or earlier allows
