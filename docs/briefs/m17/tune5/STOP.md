STOP 2026-12-02 11:09:28 docs/briefs/m17/tune5
cause: checks failed twice on the combined tree after t2b
class: check-failed
repair: run tools/check.sh <suite> for the failing name above, fix the one cause, append "HAND-FIX <job>: ..." to run.log and restart (docs/flash-digest.md "Repair a stop").
  FAIL  tools       (exit 1, 552s)  log: C:\Users\mrman\AppData\Local\Temp/thumbparty-check-20261202-105933/tools.log
        FAIL  tools/tests/sim-test.sh (20s)
          FAIL V2 app stop: only the savers who cannot afford a tile (bolts < 3) gain saveBonus; a saver who can afford one saves with no bonus: 0,3,0,5 -> 2,3,2,5
          FAIL B app stop: only last place gains saveBonus, the other savers gain 0: 0,3,0,5 -> 0,3,0,7
          FAIL tools/sim/variants_test.dart
failing tests and errors (run-check.log):
  FAIL  tools       (exit 1, 552s)  log: C:\Users\mrman\AppData\Local\Temp/thumbparty-check-20261202-105933/tools.log
        FAIL  tools/tests/sim-test.sh (20s)
          FAIL V2 app stop: only the savers who cannot afford a tile (bolts < 3) gain saveBonus; a saver who can afford one saves with no bonus: 0,3,0,5 -> 2,3,2,5
          FAIL B app stop: only last place gains saveBonus, the other savers gain 0: 0,3,0,5 -> 0,3,0,7
          FAIL tools/sim/variants_test.dart
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-12-02 10:33:59 phase: worker (worker took 16s)
  2026-12-02 10:34:00 resume t2a (applied by hand, not committed yet)
  2026-12-02 10:34:00 phase: tests-first (worker took 1s)
  2026-12-02 10:34:07 tests-first ok: tools/sim/strategies_test.dart fails on the old code
  2026-12-02 10:34:26 phase: check (tests-first took 26s)
  2026-12-02 10:34:32 combined check: the tools suite runs (a job changed a file under tools/)
  2026-12-02 10:34:32 selftest scope: every script (no test names the changed files)
  2026-12-02 10:43:51 phase: apply (check took 564s)
  2026-12-02 10:43:52 committed t2a: 1f4376c7 sim: add stop strategies and seat mixes for tune5 t2a
  2026-12-02 10:43:52 phase: review (apply took 2s)
  2026-12-02 10:44:14 phase: worker (review took 22s)
  2026-12-02 10:44:15 start t2b
  2026-12-02 10:49:31 t2b finished: result 0 (30 turns, 4 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 36/867506/68861/35276
  2026-12-02 10:49:33 phase: tests-first (worker took 319s)
  2026-12-02 10:49:41 tests-first ok: tools/sim/variants_test.dart fails on the old code
  2026-12-02 10:49:59 phase: check (tests-first took 26s)
  2026-12-02 10:50:06 combined check: the tools suite runs (a job changed a file under tools/)
  2026-12-02 10:50:06 selftest scope: every script (no test names the changed files)
  2026-12-02 10:59:30 checks failed; fetching packages and trying once more
  2026-12-02 11:09:28 STOPPED: checks failed twice on the combined tree after t2b
