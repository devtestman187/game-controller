# Review of wave11 (tune5 f2, f3)

## Summary

Verdict: small fixes
Counts: 1 must, 8 should, 5 could
Most important:
1. roadworks_places_test.dart checks (b), (d) and (e) pass on the old stopApp, so they do not show the new rule (the f2 red run says so).
2. night_sim.dart:274 says only the last place chooses; under StopModel.app every seat chooses.
3. arrival_test.dart:263-278 (i) tests a helper defined in the same test file, and the f3 red step used a stub; no FAIL line is quoted.

## Findings

- **must** tools/sim/roadworks_places_test.dart:88 (b) solo, :110 (d) kids and :123 (e) gated loser pass on the old code (f2-report.md red run, lines 21, 23, 24; the old rule offers only order.last, which is seat 3 in each case) → for (b) use order [3,0,1,2] with places [1,2,3,4] (old offers p2, new p3); for (e) put the gate on seat 3 with order [0,2,1,3] (old 0 crews, new 1 crew, p1); keep (d) as a guard and say so in its comment, or record it as an exemption.
- **should** tools/sim/night_sim.dart:274 the doc "Only the last place chooses" is wrong for StopModel.app, where stopApp gives every seat a choice (stop_app.dart:53-67) → say the last place chooses under StopModel.v3 and every seat under StopModel.app.
- **should** tools/sim/arrival_test.dart:263-278 the (i) checks call brokeShapeOk, a helper defined in this file (:58), so they test the helper, not the simulator → keep them, and say in a comment that they guard the helper; the seed checks at :275-283 are the simulator guard.
- **should** docs/briefs/m17/tune5/f3-report.md:24-25 the red step used a stub that returns true, not the all-broke hand-built shape the brief named, and no FAIL line is quoted → re-run red on the hand-built all-broke input and quote the FAIL line.
- **should** tools/sim/stop_app.dart:15-22 stopApp takes 6 parameters (state plus 5 named), over the limit of 5 → bundle the named parameters, or keep the brief's signature and list it under Decisions (it is listed there).
- **should** tools/sim/stop_app.dart:9 lines over 120 columns (also 12, 13, 76, 90, 121, all in a file f2 changed) → wrap them.
- **should** tools/sim/night_sim.dart:274 lines over 120 columns (also 275) → wrap them.
- **should** tools/sim/stop_app_test.dart:79 lines over 120 columns (also 80) → wrap them.
- **should** tools/sim/roadworks_places_test.dart:1 lines over 120 columns in a new file (also 2) → wrap them.
- **could** tools/sim/stop_app.dart:15-88 the stopApp body is about 74 lines against the guide of about 40; the choice and switch loop could become a named helper → optional, not needed for this job.
- **could** tools/sim/stop_app.dart:91 the StopState doc says the stop changes bolts, tiles and gated in place; it also adds to roadworksUsers → add that to the doc.
- **could** tools/sim/night_sim.dart:152 `lastPlaces` is a non-final field that is only mutated in place → make it final.
- **could** tools/sim/v5_stats_test.dart:216-226 the header check passes on the old code by design (the header text is byte-identical); f3 gives no tests-first exemption line → add "tests-first: exempt: refactor, header text unchanged" to docs/briefs/m17/tune5/f3-report.md.
- **could** docs/briefs/m17/tune5/f3-report.md:40 the over-120 counts (stop_app.dart 3, stop_app_test.dart 1) do not match the files: a 121-plus character search gives 6 and 2 → correct the counts.

## Decisions to confirm

- stop_app.dart:15 the 6-parameter stopApp signature was asked for by the brief; the 5-parameter rule says otherwise. Confirm, or bundle the parameters.
- stop_app.dart:33-46 a losing team in a team round now sends a crew from every seat. This is the intended behaviour in the brief, but the sim results are stale: docs/briefs/m17/tune5/sim-results-v5.csv and sim-tables-v5.md (f2-report.md Q2).
- f2 (f2-report.md:46) and f3 (f3-report.md:9) did not run `bash tools/tests/sim-test.sh`, which their briefs named; they used mine.sh as the job rules say. The "every file passes" step is therefore unproven. Run it once.
- stop_app_test.dart:79-100 runStop's `places` parameter has no caller that passes it (f2-report.md Q3). Keep it or drop it.
- f3 downgraded the unused-import item (f3-report.md:8). The analyzer claim is not shown. Accept it, or attach a `dart analyze tools/sim` output.
- stop_app.dart:91-100 StopState keeps the caller's lists by reference and stopApp mutates them (f2-report.md suggestions). Decide whether the doc says so (it links to the could at :91).

## Could not check

- Test results: no test was run. The green claims (f2-report.md:32, f3-report.md:26) come from the reports; run-findings.md has no entry for these tests.
- The roadworker expectations in roadworks_places_test.dart depend on BotProfile.chooseLastPlace (tools/sim/bots.dart), which I did not read. The expected values I checked from stop_app.dart and packages/party_host/lib/src/city/rules.dart:219-224 and RoadworksVariant r2 (cost 0, sim_rules.dart:17).
- f3's seed-based values for arrival_test.dart (:253-283) are not printed anywhere, and I did not compute them.
- run_sim_v5_test.dart imports (:4-12): I did not check each import for use, so the unused-import claim is neither confirmed nor refuted.
- Commits b6bc2fdc and a746d349 exist (git cat-file); their content was not read.
- Review-rules part A (host setups, pause, reconnect, kept state): not applicable to tools/sim; not checked.

## Commit message — a draft

review: wave11 f2 and f3 (tune5 sim), findings only

Read-only review of the Roadworks-by-place change (f2) and the run-review
musts (f3) against the guidelines, the review rules and their briefs. Writes
the findings to wave11-review-report.md; changes no code. Fixes are listed
there as one must and eight shoulds for the workers to take.

Co-Authored-By: Claude Haiku 5.5 <noreply@anthropic.com>

## Status row

wave11 review: 1 must (roadworks_places tests (b), (d), (e) pass on the old code), 8 should, 5 could. Open: fixes to the tests and docs listed above; sim-test.sh not yet run for f2 or f3.

## Delete

- none
