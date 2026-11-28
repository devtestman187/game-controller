STOP 2026-11-28 11:35:52 docs/briefs/m17/citynight1
cause: brief gate: brief-check failed: FAIL changes f5: CityNight.tryFromJson is used in packages/party_host/test/city/city_night_restore_test.dart, which no job of wave 5 or earlier allows
class: other
repair: read the cause and the lines below, fix the one cause, append "HAND-FIX <job>: ..." to run.log, then restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-11-28 11:28:07 f3 finished: result 0 (33 turns, 4 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 34/649533/47683/28269
  2026-11-28 11:28:07 phase: tests-first (worker took 282s)
  2026-11-28 11:28:17 phase: check (tests-first took 10s)
  2026-11-28 11:28:28 combined check: skips protocol connection metrics kit look arena puzzle tools (no job's change reaches them)
  2026-11-28 11:31:54 phase: apply (check took 217s)
  2026-11-28 11:31:55 committed f4: 25def7e7 citynight1: NightSettings asserts City Rush is five games
  2026-11-28 11:31:57 committed f3: 224e2845 citynight1 f3: spend guard, late-join price kept across a restore
  2026-11-28 11:31:57 phase: review (apply took 3s)
  2026-11-28 11:35:07 reviewed wave4: 7 finding(s)
  METRICS f3 worker=claude model=claude-haiku-5-5 turns=33 in=34 out=28269 cache=697216 min=3.7 wall=4.7 result=0
  METRICS f4 worker=claude model=claude-haiku-5-5 turns=22 in=28 out=10281 cache=364001 min=3.1 wall=3.7 result=0
  METRICS wave4-review worker=claude model=claude-haiku-5-5 turns=35 in=42 out=35776 cache=1161765 min=2.8 wall=- result=0
  2026-11-28 11:35:13 DONE: every job is committed. Claude reads the Summary of docs/briefs/m17/citynight1/REVIEW.md, verifies its findings and writes one fix brief
  RESULT: DONE: 8 jobs, 13 min
  2026-11-28 11:35:47 RUN_MAX_MIN=45 min (computed backstop of the jobs still to do)
  2026-11-28 11:35:47 start at 9a79508b on m17
  2026-11-28 11:35:47 worker: claude
  2026-11-28 11:35:48 proc-sweep: ORPHAN 59740 flutter_tester 38198s C:/src/flutter/bin/cache/artifacts/engine/windows-x64/flutter_tester.exe --disable-vm-service --enable-checked-mode --ve
  2026-11-28 11:35:48 proc-sweep: proc-sweep: 1 process(es) listed (1 orphaned flutter_tester/dart)
  2026-11-28 11:35:51 STOPPED: brief gate: brief-check failed: FAIL changes f5: CityNight.tryFromJson is used in packages/party_host/test/city/city_night_restore_test.dart, which no job of wave 5 or earlier allows
