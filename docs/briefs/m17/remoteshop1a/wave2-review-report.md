# remoteshop1a wave 2 review (j2, j4): report

## Summary

Verdict: small fixes
Counts: must 1, should 1, could 1
1. must: j4-report.md:7 says guard case 10 was changed; it was not, and `tools/tests/symbols-guard-test.sh:105` still requires `ignore_failure: true`, so the committed guard fails against the committed `codemagic.yaml`.
2. should: `codemagic.yaml:4` header wording (owner, Nov 26) comes from the patch, not from any job brief.
3. could: the stale-pick systest title says "a silent phone", but that phone sends a stale pick.

## Findings

- **must** docs/briefs/m17/remoteshop1a/j4-report.md:7 says `tools/tests/symbols-guard-test.sh` case 10 "now requires the step and rejects ignore_failure" (also the commit draft at :43); that file is unchanged in cb75ad58..4b5742b2 and `tools/tests/symbols-guard-test.sh:105` still greps for `ignore_failure: true`, so the guard fails on the committed `codemagic.yaml` → correct :7 and :43 to say the guard was not changed and case 10 fails until j4b edits it, as the j4 brief says.
- **should** codemagic.yaml:4 the header line "manual start only (owner, Nov 26)" was added by `docs/briefs/m17/remoteshop1a/ci-codemagic.patch` (not one of the three changes j4 lists) and cites an owner decision that no brief records → have the owner confirm the date and wording, or drop the owner attribution from the header.
- **could** packages/party_host/test/systest/remote_stop_pick_test.dart:76 the title says "a silent phone unpicked", but the second phone sends a stale locked pick at :90 → retitle it to say both phones sent stale picks and neither changed the offered pick.

## Decisions to confirm

- `stopGrace` = `stopDuration` = 30 s (packages/party_host/lib/src/city/stop_controller.dart:23): an away phone's timer can never fire before the stop closes, so during a stop the default only comes from the close. This is what Q4 asks for, but the away-timer path is then idle in practice; owner to confirm no early default is meant at all (j2 report question 2).
- The gate pick (10 s, packages/party_host/lib/src/city/gate_round.dart:12) is shorter than the 30 s grace, so an away gate winner never gets a default and the gate is not placed (j2 report question 1). Confirm this is intended.
- A returning player's Undo does nothing, because the phone has no "the host chose this" field. j2 accepts it for 1b; confirm it ships that way in 1a.
- The stop-drop test's 20 s away window (packages/party_host/test/systest/stop_drop_rejoin_test.dart `_heldAwayS`) is a chosen number (j2 report question 3).
- The codemagic header wording: see the should finding above.

## Could not check

- The test results in both reports (j2: mine.sh format 6 files, analyze, connection 42 tests, party_host 99 tests; j4: party_host 4 tests) have no output in this wave. `docs/briefs/m17/remoteshop1a/run.log:111-112` shows the wave STOPPED at a `tools/review.sh` FAIL after j2 j4 j5; its log at `.dart_tool/run-jobs/docs_briefs_m17_remoteshop1a/run-review.log` is not present, so the cause is unknown.
- Whether the new tests fail on the old code: j2 says 4 choice_round tests fail and the gateWinner test does not compile on the old lib; neither was run here. The j4 systest passes on the base by design (the brief says so); only the choice_round.dart:246 mutation run proves it, and that run did not happen in this wave.
- The host seat's `round.pick` rule has no test with a local seat. j2 says a local seat never goes away, so the default cannot reach it; I read this in packages/connection/lib/src/choice_round.dart but did not run it.
- Whether `_gatePicker` (packages/party_host/lib/src/city/stop_controller.dart:164) is reset if a controller is reused: only one controller per stop was checked.
- Checked by reading and consistent with the j2 self-check: pause cancels away timers and resume restarts them only for unconnected, not-defaulted, not-picked-while-paused players (packages/connection/lib/src/choice_round.dart:116-141). No new line over 120 columns in the changed lib files or the five changed test files; file lengths are under the limits.

## Commit message — a draft

wave2 review: j2 and j4 findings in the report

Read-only review of j2 (Q4 default Save is final, stop grace 30 s) and j4 (stale-round
systest, iOS Sentry step) against their briefs, the guidelines and the review rules.
Finding: j4-report.md says symbols-guard case 10 was changed; it was not, and it still
requires ignore_failure, so the guard fails until j4b. Open for the owner: stopGrace equal
to the stop length, the gate pick shorter than the grace, the codemagic header wording.
The test results in both reports are not re-run here.

## Status row

wave2 review (j2 j4): done, 1 must (j4 report wrongly says the symbols guard was changed; the guard still fails until j4b), 1 should (codemagic header wording from the patch), 1 could (stale-pick test title); open: owner decisions on stopGrace = stopDuration, the 10 s gate pick under the 30 s grace, and the Undo gap in 1a.

## Delete

- none
