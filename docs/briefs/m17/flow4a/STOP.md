STOP 2026-11-29 18:40:48 docs/briefs/m17/flow4a
cause: PAUSED after wave 1 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
class: other
repair: read the cause and the lines below, fix the one cause, append "HAND-FIX <job>: ..." to run.log, then restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-11-29 18:21:13 phase: worker (preflight took 22s)
  2026-11-29 18:21:14 start e1a
  2026-11-29 18:21:39 start e1b
  2026-11-29 18:26:30 start e2
  2026-11-29 18:26:31 e1b finished: result 0 (55 turns, 4 min) model claude-sonnet-5-5, ladder 1, tokens in/read/write/out 50/1027763/54386/16178
  2026-11-29 18:27:24 e1a finished: result 0 (68 turns, 5 min) model claude-sonnet-5-5, ladder 1, tokens in/read/write/out 62/1763006/86633/21412
  2026-11-29 18:31:28 e2 finished: result 0 (31 turns, 4 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 42/969144/55943/21124
  2026-11-29 18:31:28 phase: tests-first (worker took 615s)
  2026-11-29 18:32:43 tests-first ok: packages/party_host/test/night_final_test.dart fails on the old code
  2026-11-29 18:33:22 phase: check (tests-first took 114s)
  2026-11-29 18:33:52 combined check: skips protocol connection metrics kit look arena puzzle tools (no job's change reaches them)
  2026-11-29 18:37:56 checks failed; fetching packages and trying once more
  2026-11-29 18:40:41 phase: apply (check took 439s)
  2026-11-29 18:40:41 finding: e1b's report has no Summary block in its first 40 lines
  2026-11-29 18:40:43 committed e1b: 127fabbc flow4a e1b: a restart after game 5 still runs the last stop
  2026-11-29 18:40:43 finding: e1a's report has no Summary block in its first 40 lines
  2026-11-29 18:40:45 committed e1a: 7e29e46e flow4a e1a: City Rush night is final only after the last stop
  2026-11-29 18:40:46 committed e2: 8e5efbf4 flow4a e2: City Rush start card shows a fixed 5-game pill
  2026-11-29 18:40:47 phase: review (apply took 6s)
  2026-11-29 18:40:47 STOPPED: PAUSED after wave 1 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
