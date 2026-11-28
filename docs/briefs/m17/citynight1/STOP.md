STOP 2026-11-28 10:33:12 docs/briefs/m17/citynight1
cause: PAUSED after wave 1 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
class: other
repair: read the cause and the lines below, fix the one cause, append "HAND-FIX <job>: ..." to run.log, then restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-11-28 10:20:45 worker: claude
  2026-11-28 10:20:46 proc-sweep: ORPHAN 59740 flutter_tester 33696s C:/src/flutter/bin/cache/artifacts/engine/windows-x64/flutter_tester.exe --disable-vm-service --enable-checked-mode --ve
  2026-11-28 10:20:46 proc-sweep: proc-sweep: 1 process(es) listed (1 orphaned flutter_tester/dart)
  2026-11-28 10:20:46 run-base 7404085e75edef79238c18da07ee68947e2bb9d7
  2026-11-28 10:21:02 phase: preflight
  2026-11-28 10:21:08 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-11-28 10:21:23 phase: worker (preflight took 22s)
  2026-11-28 10:21:24 start g3w
  2026-11-28 10:21:49 start g3x
  2026-11-28 10:26:29 g3x finished: result 0 (33 turns, 4 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 40/833774/57769/30828
  2026-11-28 10:27:37 g3w finished: result 0 (33 turns, 6 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 46/1251531/65893/37543
  2026-11-28 10:27:37 phase: tests-first (worker took 374s)
  2026-11-28 10:28:46 tests-first ok: packages/party_host/test/city/city_night_test.dart fails on the old code
  2026-11-28 10:29:31 phase: check (tests-first took 114s)
  2026-11-28 10:29:45 combined check: skips protocol connection metrics kit look arena puzzle tools (no job's change reaches them)
  2026-11-28 10:33:07 phase: apply (check took 216s)
  2026-11-28 10:33:09 committed g3x: eaec7f56 Add a City Rush night type to the night setup
  2026-11-28 10:33:11 committed g3w: 76257fb9 citynight1: per-night team Bolts, places 5-8, and the CityNight state
  2026-11-28 10:33:11 phase: review (apply took 4s)
  2026-11-28 10:33:12 STOPPED: PAUSED after wave 1 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
