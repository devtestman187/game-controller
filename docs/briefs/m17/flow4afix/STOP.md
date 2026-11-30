STOP 2026-11-29 20:05:26 docs/briefs/m17/flow4afix
cause: PAUSED after wave 1 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
class: other
repair: read the cause and the lines below, fix the one cause, append "HAND-FIX <job>: ..." to run.log, then restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-11-29 19:51:45 run-base ca8b6af09a09c28bac766d6ad088111a65d2d486
  2026-11-29 19:51:52 phase: preflight
  2026-11-29 19:51:59 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-11-29 19:52:14 phase: worker (preflight took 22s)
  2026-11-29 19:52:14 start g1
  2026-11-29 19:52:40 start g2
  2026-11-29 19:56:40 start g3
  2026-11-29 19:56:41 g2 finished: result 0 (13 turns, 3 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 22/228536/16526/7704
  2026-11-29 19:57:34 g1 finished: result 0 (53 turns, 5 min) model claude-sonnet-5-5, ladder 1, tokens in/read/write/out 60/1193237/44796/15261
  2026-11-29 19:59:48 g3 finished: result 0 (22 turns, 2 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 26/299415/22843/13644
  2026-11-29 19:59:49 phase: tests-first (worker took 455s)
  2026-11-29 20:01:05 tests-first ok: packages/party_host/test/gate_banner_dot_test.dart fails on the old code
  2026-11-29 20:01:19 phase: check (tests-first took 90s)
  2026-11-29 20:01:30 combined check: skips protocol connection metrics kit look arena puzzle tools (no job's change reaches them)
  2026-11-29 20:05:18 phase: apply (check took 239s)
  2026-11-29 20:05:20 committed g2: 009507c2 Test: the every-seat-away no-stop test reaches the away check
  2026-11-29 20:05:22 committed g1: 50996e18 flow4afix g1: gate banner dot uses the badge color
  2026-11-29 20:05:24 committed g3: 848f348b flow4afix g3: NightText.lastRoundChip; flow4a e3/e4 report sections
  2026-11-29 20:05:25 phase: review (apply took 7s)
  2026-11-29 20:05:26 STOPPED: PAUSED after wave 1 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
