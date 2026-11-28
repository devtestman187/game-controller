# Review of stop3a f1 (wave 6)

## Summary
verdict: needs Claude
counts: must 3 · should 5 · could 2
1. The worker wrote the tests after the code and never saw them fail (f1-report.md:16); the brief asked for tests first.
2. The reveal-hold path that ends on a night end (city_stop_provider.dart:123) has no test, and the save check in test (b) cannot fail (city_stop_mount_test.dart:244).
3. The stop hook keeps an unused `bool _` parameter (night_flow_provider.dart:38); removing it needs night_flow_controller.dart:141, which is outside `allow:`.

## Findings
- **must** docs/briefs/m17/stop3a/f1-report.md:1 The report has no part A self-check (A1 to A6 are not answered), and run-findings.md says it has no Summary block → add the six one-line self-check answers, each with its test, and a Summary block.
- **must** docs/briefs/m17/stop3a/f1-report.md:16 Question 1 says the tests were "written with the code, not seen failing first", which breaks the brief's step 1 and G9 "tests come first" → rerun the new tests against the pre-change lib and report which fail, with the failure reason.
- **must** packages/party_host/test/city/city_stop_mount_test.dart:275 The test "a host that is not a server host gives no rounds" passes on the old code, since `cityStopRoundsProvider` is unchanged in this job; it pins existing behaviour the brief asked for, so Claude decides whether it counts → keep it and say so in the report, or drop it.
- **should** packages/party_host/lib/src/night/city_stop_provider.dart:123 `await Future.any([_holdReveal(), nightEnded.future])` is new, and no test ends the party night while the reveal is held (test (b) ends it during the round) → add a test that ends the night after the reveal shows and checks run() completes at once, state null, and no further commit.
- **should** packages/party_host/test/city/city_stop_mount_test.dart:244 `CityNightSave(...).load(...)` isNull cannot fail for a stop bug, because `end()` already clears the save (party_night.dart:136-141) → count the saves or commits through a fake and assert that none happened after the night ended.
- **should** packages/party_host/lib/src/night/night_flow_provider.dart:38 `stop(int round, bool _)` keeps an unused parameter, which G2 rejects and brief item 3 asked to remove; the type it fills is `stopHook` at night_flow_controller.dart:141 → change that type to `(int round)` in a job that allows night_flow_controller.dart, or Claude confirms the `_` as a decision.
- **should** packages/party_host/lib/src/night/night_flow_provider.dart:39 The `ref.listen` line is over 120 columns, so brief item 4 was not done (the report says it was left "to dart format") → wrap the line by hand, then rerun format.
- **should** docs/briefs/m17/stop3a/f1-report.md:18 Brief step 5 asked for `tools/review.sh`, which was not run, and the report says "only mine.sh as instructed", which the brief does not say → run tools/review.sh, or report it as not done without the "as instructed" wording.
- **could** packages/party_host/lib/src/night/city_stop_provider.dart:111 The listener's `night` parameter shadows the local `night` from line 97 → rename it to `next`.
- **could** packages/party_host/test/city/city_stop_mount_test.dart:303 The new footer widget test runs at one size and one look (default `pumpHost`) → add the all-looks helper from packages/party_host/test/support/all_looks.dart, as review rule A6 asks for UI tests.

## Decisions to confirm
- The hook keeps `(int, bool)` with an unused `bool _` (night_flow_provider.dart:38) because night_flow_controller.dart:141 is outside `allow:`; Claude should choose between a type change in a later job and keeping it.
- `run()` now returns without commit or save when the party night ends (city_stop_provider.dart:118-120); this matches the brief, and the stop's reveal is not shown in that case.
- A night that ends during the reveal hold ends the hold at once (city_stop_provider.dart:123); this is not a brief item, and it has no test (see Findings).

## Could not check
- Test runs: I did not run mine.sh or the tests. The "fails on the old code" statements come from reading the code: test (b) hangs on the old `await controller.result`; test (d) fails on the old code because `result` never completes after cancel (stop_controller.dart:64-66); the footer test fails on the old code through the `nightBumper` and `ScoreRow` checks.
- The "60 tests, format and analyze clean" claim in f1-report.md:9-10 is not re-checked; I cannot say whether `dart format` accepts night_flow_provider.dart:39 as written.
- Test (d) disposes the container twice (city_stop_mount_test.dart:254 and the tearDown at :125); I did not check whether Riverpod accepts a second dispose.
- Docs that describe the scoreboard footer during a stop were not searched, because the job did not touch them.

## Commit message — a draft
(none: this is a review; no code is committed)

## Status row
stop3a wave6 review of f1: 3 must, 5 should, 2 could; open: self-check missing, tests-first not shown, reveal-hold night end untested, unused hook parameter, one long line, review.sh not run.

## Delete
- none
