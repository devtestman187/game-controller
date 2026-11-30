## Summary

small fixes
- Counts: must 2 · should 4 · could 2 (8 findings in total)
- must: gate_test.dart:43 and night_end_restart_test.dart:33 are over the 120-column limit (dart format will not pass them as written)
- should: gate_test.dart:79-80 counts gate offers instead of checking that the winner got the one offer
- should: s6end-report.md:12 names the wrong failing assertion for its mutation; the mutations in all three reports were never run

## Findings

- **must** packages/party_host/test/systest/gate_test.dart:43 Lines 43, 69 and 85 are longer than 120 columns (line 43 is about 122). → Wrap the signature and the two `expect`/`until` calls the way dart format does.
- **must** packages/party_host/test/systest/night_end_restart_test.dart:33 The `rig.pay({...})` line is longer than 120 columns. → Wrap it across lines as dart format does.
- **should** packages/party_host/test/systest/gate_test.dart:79-80 The check counts all phones with a gate offer against `phones.containsKey(winnerId) ? 1 : 0`, so an offer to the wrong phone would still pass if the count matched. → Assert that the winner's phone has the gate offer (test 2) and that no other phone does.
- **should** docs/briefs/m17/cityS1/s5gate-report.md:18 The mutation is claimed to make both tests fail, but no run of it is recorded. → Apply it once, record the failing test names, and revert.
- **should** docs/briefs/m17/cityS1/s6end-report.md:12 The report says removing `|| city.stopCommitted(night.rounds)` fails the "no final / no crown before the last stop" expectations. Before the stop `stopCommitted` is false, so those pass; the failing assertion is the post-stop one at night_end_restart_test.dart:81. → Correct the report to name line 81 and record a run.
- **should** docs/briefs/m17/cityS1/s7drop-report.md:19 The mutation says to delete `_startAwayTimer(id)` in the `!isLive && _connected.remove(id)` branch and cites choice_round.dart:260, which is the branch header, not the call; it also says `picked: null` at lines 295-296, but those lines set `pickedCount` and `locked`. → Cite the exact call line and the field names, and run the mutation once.
- **could** packages/party_host/test/systest/gate_test.dart:43 `_gateAndOpen` runs about 50 lines, over the roughly 40-line guide. → Move the post-pick block (lines 67-91) into a named helper.
- **could** packages/party_host/test/systest/night_end_restart_test.dart:33 `placeBolts(3, 3)` repeats the gate game as a bare 3 while the file already has `_gateGame`. → Use `_gateGame` for the game argument.

## Decisions to confirm

- The three test files are exempt from tests-first (the brief says no lib change), but review-rules part B treats a new test that passes on the old code as a must. Confirm the exemption holds, with the one mutation per file as the proof that each test guards something.
- stop_drop_rejoin_test.dart:116-145: a phone that comes back after its default Save can still send a Build pick, because `_storePick` (packages/connection/lib/src/choice_round.dart:157) replaces the default. No test covers this; the owner should decide whether it is a bug.
- stop_drop_rejoin_test.dart:147-176 pins that a phone away 32 s misses the stop. That follows the current 30 s stop length (`stopDuration`), so a change to that length changes this test. Confirm this is the intended rule.

## Could not check

- I did not run `flutter test`, `dart format`, `dart analyze` or `tools/mine.sh` (read-only job). The "run twice, stable" and "mine.sh ok" claims in the three reports are unverified.
- The mutations were not applied, so "fails with the mutation" is unverified for all three files.
- Line lengths were measured with grep (`^.{121,}$`), not with dart format output.
- The diff range was checked with `git diff --stat`: the only changes are the three test files and the three reports; no lib file changed. I read the test files whole rather than as patches.
- The three reports have no Summary block (run-findings.md lines 1-4), so I could not check them against that section.
