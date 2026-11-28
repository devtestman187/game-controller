STOP 2026-11-28 11:21:20 docs/briefs/m17/citynight1
cause: a touched lib file is over 380 lines and must be split: packages/party_host/lib/src/city/city_night.dart:1 (383 lines) ; nothing of this wave is committed
class: size
repair: split the lib file named in the cause to under 380 lines (docs/coding-guidelines.md G3), append "HAND-FIX <job>: ..." to run.log, restart.
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-11-28 11:12:08 phase: preflight
  2026-11-28 11:12:15 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-11-28 11:12:30 phase: worker (preflight took 22s)
  2026-11-28 11:12:30 skip g3w (already done)
  2026-11-28 11:12:31 skip g3x (already done)
  2026-11-28 11:12:46 phase: worker (worker took 16s)
  2026-11-28 11:12:47 skip k5b (already done)
  2026-11-28 11:12:47 skip g3y (already done)
  2026-11-28 11:13:03 phase: worker (worker took 17s)
  2026-11-28 11:13:03 skip f1 (already done)
  2026-11-28 11:13:04 skip f2 (already done)
  2026-11-28 11:13:19 phase: worker (worker took 16s)
  2026-11-28 11:13:20 start f3
  2026-11-28 11:13:45 start f4
  2026-11-28 11:16:41 f3 finished: result 0 (19 turns, 3 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 18/264223/34725/14052
  2026-11-28 11:17:38 f4 finished: result 0 (19 turns, 3 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 22/259762/20152/7242
  2026-11-28 11:17:39 phase: tests-first (worker took 260s)
  2026-11-28 11:17:45 phase: check (tests-first took 6s)
  2026-11-28 11:17:55 combined check: skips protocol connection metrics kit look arena puzzle tools (no job's change reaches them)
  2026-11-28 11:21:20 STOPPED: a touched lib file is over 380 lines and must be split: packages/party_host/lib/src/city/city_night.dart:1 (383 lines) ; nothing of this wave is committed
