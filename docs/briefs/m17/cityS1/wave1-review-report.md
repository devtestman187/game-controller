# cityS1 wave 1 review (rig job, commit 1fcdaf69)

## Summary
Verdict: small fixes
Counts: must 0, should 6, could 3
1. The rig report has no `## Summary` block and no review-rules part A self-check lines (docs/briefs/m17/cityS1/rig-report.md:1).
2. `CityRig.open` takes 9 parameters, over the 5-parameter rule; the SPEC fixes that signature, so it needs a decision (packages/party_host/test/systest/city_rig.dart:79).
3. Line 65 of the test is over 120 columns, which dart format would reflow, so the report's `tools/mine.sh: ok` cannot be confirmed (packages/party_host/test/systest/remote_stop_pick_test.dart:65).

## Findings
- **should** docs/briefs/m17/cityS1/rig-report.md:1 The report has no `## Summary` block within its first 40 lines (COMMON.md requires one; run.log:17 already flags it) → add a Summary of at most 30 lines in the first 40 lines.
- **should** docs/briefs/m17/cityS1/rig-report.md:33 The report has no answers to review-rules part A (host setups, kept state, combinations, folder, looks); only the phone host with a local player is tested and no TV host or "Show on this device" host is covered → add one line per A item, each naming its test or saying "not affected".
- **should** packages/party_host/test/systest/city_rig.dart:79 `CityRig.open` has 9 parameters (tester plus 8 named), over the guideline's limit of 5 → group the options into a value object, or record the SPEC exception (see Decisions).
- **should** packages/party_host/test/systest/remote_stop_pick_test.dart:65 The line is over 120 columns, so dart format would reflow it, and the report's `tools/mine.sh: ok` claim is not in run.log → wrap the call as dart format does, then re-run tools/mine.sh and record the result.
- **should** packages/party_host/test/systest/city_rig.dart:122 `!` is used on provider reads with no check on the line before (also :145, :159, :187, :198, and remote_stop_pick_test.dart:22) → read with `?? fail('<what is missing>')`, as line 175 does.
- **should** docs/briefs/m17/cityS1/rig-report.md:16 The brief asks for ONE mutation; the report gives two (choice_round.dart:246 and `_storePick`), and neither was run → name the one mutation for the main test, and say whether it was run and what failed.
- **could** packages/party_host/test/systest/city_rig.dart:170 The stop's Bolts are taken from the app's own reveal (`builds`, `saved`, `openedGate`) and its rules, so the stop part of "the Bolts equal the hand count" cannot catch a wrong reveal; test 1 pins builds and saved, which limits the gap → compute the stop's expected Bolts from the picks and `tileCost` by hand in the test.
- **could** packages/party_host/test/systest/remote_stop_pick_test.dart:38 The reason says "the panel was not used for it", but no assertion checks that; it holds only because `pickCard` takes the remote path → drop the claim from the reason, or assert it.
- **could** packages/party_host/test/systest/city_rig.dart:156 The dartdoc line is over 120 columns → rewrap it.

## Decisions to confirm
- The `tests-first: exempt` claim: run.log:13 says the test "fails on the old code", but city_rig.dart is new in 1fcdaf69, so on the base the file fails to compile. That shows nothing about behaviour; the exemption itself is consistent with the brief.
- The 9-parameter `open` signature is copied from SPEC.md "Shared rig"; confirm whether that is an accepted exception to the 5-parameter rule or whether it should become a value object (the SPEC would change too).
- The brief header says `changes: CityRigHelper` (docs/briefs/m17/cityS1/rig.md:4), but the job and SPEC name the class `CityRig`; the job used `CityRig`.
- Options built but not exercised by any test (`isNewNight: false`, `prefs`, `picker` and `length` other than the defaults, `remotePhones` other than 2, `localPlayer: false`, `look: tv`, `mount: true`, `gatePick`). The SPEC asks for some of these for later scenarios. Confirm they stay; the report lists only the last three.

## Could not check
- Test results: I did not run the tests, the format or the analyzer (a read-only review). The 3-pass result and the `tools/mine.sh` result are not in run.log, so they are unverified.
- Whether `dart format` would reflow line 65 is inferred from its length (over 120 columns), not run.
- Pause, host-away and player-away combinations with the remote stop pick are not covered by the rig or the three tests; I did not check whether the brief required them.

## Commit message
review: cityS1 wave 1 (rig job) findings

Read-only review of 1fcdaf69 against the coding guidelines, review rules
and the rig brief. Writes the findings only: no code, test or brief
changed. Findings: a missing Summary and part A self-check in the rig
report; a 9-parameter CityRig.open (SPEC-fixed); lines over 120 columns;
unchecked `!` on provider reads; two mutations where one was asked.

## Status row
cityS1 wave 1 (rig) reviewed: verdict small fixes (0 must, 6 should, 3 could); open: report Summary and part A lines, `open` parameter decision, line 65 format, `!` checks, one mutation named and run; scenario 3 tests otherwise pass review.

## Delete
- none
