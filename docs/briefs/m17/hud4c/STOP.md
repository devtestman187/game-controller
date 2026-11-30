STOP 2026-11-30 06:42:57 docs/briefs/m17/hud4c
cause: checks failed twice on the combined tree after f5
class: check-failed
repair: run tools/check.sh <suite> for the failing name above, fix the one cause, append "HAND-FIX <job>: ..." to run.log and restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  FAIL  host        (exit 1, 147s)  log: C:\Users\mrman\AppData\Local\Temp/thumbparty-check-20261130-064012/host.log
        06:40:45.182 [host] Best times: FormatException: Unexpected character (at character 1)
        06:40:45.197 [host] Best times: FormatException: Unexpected character (at character 1)
        Expected: false
          Actual: <true>
        00:24 +448 -1: E:/AI/game-controller-m17/packages/party_host/test/city/city_hud_real_font_test.dart: the phone Plaza pill does not meet the legend card rect, measured in Fredoka [E]
          Test failed. See exception logs above.
  (+3 more)
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-11-30 06:31:37 skip f1 (already done)
  2026-11-30 06:31:38 skip f2 (already done)
  2026-11-30 06:31:53 phase: worker (worker took 16s)
  2026-11-30 06:31:53 skip b (already done)
  2026-11-30 06:32:09 phase: worker (worker took 16s)
  2026-11-30 06:32:09 skip f3 (already done)
  2026-11-30 06:32:10 skip r (already done)
  2026-11-30 06:32:25 phase: worker (worker took 16s)
  2026-11-30 06:32:26 WARN: f4 was committed by hand (a77b4972); a plain restart would skip its tests-first proof and worker review, so both run now
  2026-11-30 06:32:26 hand-fixed f4: tests-first proof and worker review done (marked in done.txt)
  2026-11-30 06:32:26 skip f4 (already done)
  2026-11-30 06:32:26 wave 5 review skipped: the committed wave5-review-report.md already covers f4
  2026-11-30 06:32:42 phase: worker (worker took 17s)
  2026-11-30 06:32:43 start f5
  2026-11-30 06:35:59 f5 finished: result 0 (27 turns, 3 min) model claude-sonnet-5-5, ladder 1, tokens in/read/write/out 30/349774/22563/8599
  2026-11-30 06:35:59 phase: tests-first (worker took 197s)
  2026-11-30 06:36:04 phase: check (tests-first took 5s)
  2026-11-30 06:36:12 combined check: skips protocol connection metrics kit look arena puzzle tools (no job's change reaches them)
  2026-11-30 06:40:09 checks failed; fetching packages and trying once more
  2026-11-30 06:42:57 STOPPED: checks failed twice on the combined tree after f5
