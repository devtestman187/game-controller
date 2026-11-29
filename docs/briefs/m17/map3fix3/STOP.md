STOP 2026-11-29 14:42:26 docs/briefs/m17/map3fix3
cause: PAUSED after wave 1 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
class: other
repair: read the cause and the lines below, fix the one cause, append "HAND-FIX <job>: ..." to run.log, then restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-11-29 14:30:17 RUN_MAX_MIN=319 min (computed backstop of the jobs still to do)
  2026-11-29 14:30:17 start at e7f44822 on m17
  2026-11-29 14:30:17 worker: claude
  2026-11-29 14:30:18 proc-sweep: ORPHAN 59740 flutter_tester 135068s C:/src/flutter/bin/cache/artifacts/engine/windows-x64/flutter_tester.exe --disable-vm-service --enable-checked-mode --ve
  2026-11-29 14:30:18 proc-sweep: proc-sweep: 1 process(es) listed (1 orphaned flutter_tester/dart)
  2026-11-29 14:30:19 run-base e7f4482281c6e4d35842d049aa749e844f5809d5
  2026-11-29 14:30:36 phase: preflight
  2026-11-29 14:30:42 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-11-29 14:30:58 phase: worker (preflight took 22s)
  2026-11-29 14:30:58 start scale1
  2026-11-29 14:38:15 scale1 finished: result 0 (99 turns, 7 min) model claude-sonnet-5-5, ladder 1, tokens in/read/write/out 62/1629145/90164/32557
  2026-11-29 14:38:29 WARN: job scale1 used 99 turns, over its cap of 60 (its own checks passed; accepted)
  2026-11-29 14:38:29 phase: tests-first (worker took 451s)
  2026-11-29 14:38:37 phase: check (tests-first took 8s)
  2026-11-29 14:38:48 combined check: skips protocol connection metrics kit look arena puzzle tools (no job's change reaches them)
  2026-11-29 14:42:23 phase: apply (check took 226s)
  2026-11-29 14:42:23 finding: scale1's report has no Summary block in its first 40 lines
  2026-11-29 14:42:25 committed scale1: fd639b13 map3fix3 scale1: board 120 -> 129.5 units a tile, names re-placed
  2026-11-29 14:42:25 phase: review (apply took 2s)
  2026-11-29 14:42:26 STOPPED: PAUSED after wave 1 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
