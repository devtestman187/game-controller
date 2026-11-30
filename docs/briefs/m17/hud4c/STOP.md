STOP 2026-11-30 06:20:01 docs/briefs/m17/hud4c
cause: checks failed twice on the combined tree after f4
class: check-failed
repair: run tools/check.sh <suite> for the failing name above, fix the one cause, append "HAND-FIX <job>: ..." to run.log and restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  FAIL  host        (exit 1, 143s)  log: C:\Users\mrman\AppData\Local\Temp/thumbparty-check-20261130-061721/host.log
        06:17:52.518 [host] Best times: FormatException: Unexpected character (at character 1)
        06:17:52.532 [host] Best times: FormatException: Unexpected character (at character 1)
        00:14 +163 -1: E:/AI/game-controller-m17/packages/party_host/test/city/art/city_gate_head_test.dart: the pill and its shadow miss the Plaza pill, the district name pills, the roofs and the HUD rooms [E]
          Expected: empty
            Actual: [
        00:20 +367 -2: E:/AI/game-controller-m17/packages/party_host/test/city/art/gate_anchor_search_test.dart: the committed table clashes with no head, badge, roof, sign, pill or HUD room on all 3 frames [E]
  (+8 more)
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-11-30 06:06:36 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-11-30 06:06:52 phase: worker (preflight took 22s)
  2026-11-30 06:06:52 skip a (already done)
  2026-11-30 06:06:52 skip m (already done)
  2026-11-30 06:07:08 phase: worker (worker took 16s)
  2026-11-30 06:07:08 skip f1 (already done)
  2026-11-30 06:07:09 skip f2 (already done)
  2026-11-30 06:07:24 phase: worker (worker took 16s)
  2026-11-30 06:07:24 skip b (already done)
  2026-11-30 06:07:40 phase: worker (worker took 16s)
  2026-11-30 06:07:40 skip f3 (already done)
  2026-11-30 06:07:41 skip r (already done)
  2026-11-30 06:07:56 phase: worker (worker took 16s)
  2026-11-30 06:07:57 start f4
  2026-11-30 06:12:52 f4 finished: result 0 (54 turns, 4 min) model claude-sonnet-5-5, ladder 1, tokens in/read/write/out 48/894197/52515/16632
  2026-11-30 06:12:53 phase: tests-first (worker took 297s)
  2026-11-30 06:12:57 phase: check (tests-first took 4s)
  2026-11-30 06:13:11 combined check: skips protocol connection metrics kit look arena puzzle tools (no job's change reaches them)
  2026-11-30 06:17:18 checks failed; fetching packages and trying once more
  2026-11-30 06:20:00 STOPPED: checks failed twice on the combined tree after f4
