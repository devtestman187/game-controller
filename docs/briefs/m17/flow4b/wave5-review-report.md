# flow4b wave 5 review: s6 (commit da3cc2cb)

## Summary
Verdict: needs Claude
Counts: 2 must, 6 should, 3 could
1. must: the reveal map plays every step, but the stop holds only `revealCapMs` (20 s), so a long reveal is cut off mid-animation (stop_reveal_map.dart:76).
2. must: s6-report.md has no Part A self-check, no Summary block and no format/analyze/test results.
3. should: the two new tests go into an existing file, against the worker rule "new tests in a new file"; the brief's allow list named only existing files, so the job should have stopped.

## Findings
- **must** packages/party_host/lib/src/ui/stop_reveal_map.dart:76 `_advance` plays all steps, but the stop's hold is `min(holdMs, revealCapMs)` (stop_reveal_steps.dart:73, used at city_stop_provider.dart:172-175), so the stop moves on when the hold ends while the map is still playing. Example: 16 tiles, each passing a rival: the steps need 400 + 16×600 + 16×900 = 24400 ms, the hold is min(26400, 20000) = 20000 ms, so the map is cut 4400 ms early → cap the steps in the view (or pass the cut-off to the map) so the map and the hold end together, and test it.
- **must** docs/briefs/m17/flow4b/s6-report.md:1 the report has no Part A self-check (review-rules A1–A6, one line each with its test; coding-guidelines §11), no Summary block (run-findings.md already flags this for s6), and no result for `format`, `analyze` or the tests → add the self-check, the Summary and the check results.
- **should** packages/party_host/test/city/stop_view_thumby_test.dart:198 the two new tests are in an existing file; the worker rule is "new tests in a NEW file", and the brief's allow list did not allow a new file, so the right move was a stop (s6-report.md:13 gives "a file's length" as the reason, which is not a brief rule) → move them to a new file in a follow-up job, or Claude decides to keep them here.
- **should** packages/party_host/test/city/stop_view_thumby_test.dart:198 no evidence the new tests fail on the old code: they do not compile there (s6-report.md:14), and the brief's item 3 said tests first → add the test file in a separate step and record its failure on the old code, or record the exemption.
- **should** packages/party_host/lib/src/ui/city_stop_panel.dart:93 `_stepsOf` (cache, "computed once per reveal") has no test; brief item 2 is unproven → add a panel test that builds twice and checks `revealSteps` is computed once (or check the identity of the steps list).
- **should** packages/party_host/lib/src/ui/city_stop_view.dart:49 the class doc says "every choice revealed at once" and the constructor doc (57-58) does not mention the tile reveal; both are now wrong → say the map plays the reveal tile by tile when `before` and `revealSteps` are set.
- **should** packages/party_host/lib/src/ui/city_stop_view.dart:59 the constructor now takes 10 parameters (was 6; guidelines §3 allows 5) and four of them (`before`, `revealSteps`, `nameOf`, `colorOf`) are all-or-nothing → group them into one value object (e.g. a `StopRevealPlay`) that is null when no reveal plays.
- **should** packages/party_host/lib/src/ui/stop_reveal_map.dart:65 the map's steps run on plain `Timer`s, while the hold that ends the stop runs on `nightScheduleProvider` (city_stop_provider.dart:179-184); if a pause stops the night's schedule, the map keeps playing and the two disagree (review-rules B2, A3). No test covers a pause during the reveal → check what `nightScheduleProvider` does on pause and either use it for the map or write the pause pair as a test.
- **could** packages/party_host/lib/src/ui/city_stop_view.dart:86 the field doc says "[reveal], [before], this, [nameOf] and [colorOf]"; "this" means `revealSteps` → name it.
- **could** packages/party_host/lib/src/ui/city_stop_view.dart:108 `final steps = revealSteps;` reads the field while the top-level function `revealSteps` (stop_reveal_steps.dart:48) has the same name; rename the field or the function's local use to avoid the shadow.
- **could** packages/party_host/lib/src/ui/city_stop_panel.dart:98 the cache keeps the last reveal's steps and boards after the reveal ends (bounded, not cleared); clear `_stepsReveal` and `_steps` when `reveal` is null, or say why not.

## Decisions to confirm
- Tests placed in `stop_view_thumby_test.dart`, not a new file: a worker-rule breach (see the should above); Claude to decide.
- `nameOf` and `colorOf` added to CityStopView beyond the brief's `before` and steps: disclosed in s6-report.md:12; needed by StopRevealMap; safe, but it is the reason for the 10-parameter constructor.
- The reveal's hold cap (20 s) is not applied to the map: the job did not implement it and the report does not mention it (the cap is in stop_reveal_steps.dart:23-24).
- The brief says "no render test" (s6.md:2), while the two new tests pump and render the view in every look: the worker read the rule as "no golden test"; Claude to confirm.
- "Stop ... no new widget": the job added no widget, but it made the map slot switch between two widgets on `reveal` and `before`; no test covers the switch back to the static map when the next stop opens (reveal set to null).

## Could not check
- Tests and analyze were not run by this review (read-only job); results are from reading the code and s6-report.md only. The runner log (run.log:279) shows only "finished result 0".
- Host setups (A1): I did not check whether a phone on "Play on this phone" or "Show on this device" mounts CityStopPanel, or whether it shows the static map there.
- Whether `nightScheduleProvider` stops on a pause (finding above) was not read.
- The look checks (A6): the new tests use `forEachLook`, but I did not check which sizes the widget is pumped at in each look.
- The overtake arithmetic in s6-report.md:9 was checked by hand against stop_reveal_steps.dart:86-98 and matches (step 0 passes p1, step 1 passes no one; [1,1] → [2,1] at 400 ms → [2,2] at 1900 ms).

## Commit message
None: this review is read-only and changes no code.

## Status row
flow4b wave 5 (s6) reviewed read-only: 2 must, 6 should, 3 could. Open: reveal cap cuts the map (stop_reveal_map.dart:76), the report lacks the self-check and check results, tests in an existing file, no tests-first proof, untested panel cache, stale class doc.

## Delete
- none
