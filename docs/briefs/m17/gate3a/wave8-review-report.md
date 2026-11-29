# Wave 8 review: gate3a f1 and f2

## Summary

small fixes
- counts: must 1, should 1, could 3
1. **must** `stop_gate_test.dart:147` uses `(await tester.runAsync(_rig))!` with no check on the line before. f2 removed this same pattern (`dir!`) from city_night_frame_test.dart.
2. **should** f1-report.md has no part A self-check and no Summary block (run-findings.md says the same).
3. **could** `stop_gate_test.dart:25` `_pastDeadlineMs` is documented and named as "past a deadline", but line 149 uses it to stop 1 ms short of one.

## Findings

- **must** packages/party_host/test/city/stop_gate_test.dart:147 `final rig = (await tester.runAsync(_rig))!;` puts a `!` on a nullable result with nothing proving it, which breaks the guideline on `!` → write `final rig = await tester.runAsync(_rig); if (rig == null) fail('no rig');` as f2 did at city_night_frame_test.dart:264-265.
- **should** docs/briefs/m17/gate3a/f1-report.md:1 the report has no Summary block and no part A self-check (review-rules.md A, "every job"), and run-findings.md notes the missing Summary → add both sections to the report.
- **could** packages/party_host/test/city/stop_gate_test.dart:24-25 and :149 `_pastDeadlineMs` is documented as "how far past a deadline a test moves the clock", but line 149 subtracts it (`gatePickDuration.inMilliseconds - _pastDeadlineMs`) to stop 1 ms before the deadline → rename to something like `_nearDeadlineMs` and change the doc to "how far from a deadline a test moves the clock".
- **could** packages/party_host/test/city/stop_gate_test.dart:162-164, 176-178, 187-189, 199-201, 210-212 the same three-line positive control (`final control = await _rig(); control.controller.start(); expect(control.built.first.setup.title, ShopText.gatePickTitle);`) is repeated five times → move it into one helper, e.g. `_expectPickRoundStarts()`, and call it from each guard test.
- **could** packages/party_host/test/city/stop_gate_test.dart:203 `roundNumber: control.night.rules.gateGame` takes the round from the non-kids control rig, not from the kids night it tests; the value is the same (rules.dart:153 copies `gateGame`), but a reader will take it for the kids night's rule → use the literal with a named constant, or leave as is and say so in a comment.

## Decisions to confirm

- f1 left the cancel test (stop_gate_test.dart:236-247) and the short-of-Bolts test (:264-278 in the current file) without a positive control. f1's reading is right: the brief's "cases near :201 and :245 that assert only that the build round starts" do not match them (pre-f1 lines 201 and 245 are the cancel test and the short-of-Bolts test; the cancel test asserts no gate and one round, the short-of-Bolts test asserts Bolts kept and gate closed). Confirm no control is wanted there.
- f2 did not wrap city_night_frame_test.dart:79. The brief said 121 columns; the line is 120 columns of content (the file has CRLF line endings, which a plain `.` count includes). f2 reports `dart format` changes nothing. Confirm.
- f2 now calls `first.t.close()` before the restart (as the brief asked), so the first host, server and phones are disposed before the second opens. This changes what the restart test runs against; the restart expectations are unchanged.

## Could not check

- No tests, format or analyze were run by me; this job is read-only and I did not run the suites.
- The "passes on the old code" question for stop_gate_test.dart: reasoned from the code, not run. The positive controls (lines 164, 178, 189, 201, 212) fail on code with no pick logic, and the timeout test fails at line 154 (`built.length` 2 expected, 1 seen) on that code. Only a run on the old code would show this.
- city_night_frame_test.dart:282 (`first.t.close()`): whether `host.dispose()` writes or changes the saved night that the second rig loads was not traced; only the test's pass result would show it, and I did not see its output.

## Commit message — a draft

Review: wave8 f1 and f2 (gate3a) findings in the report

Review of the stop_gate_test and city_night_frame_test changes against the
guidelines, the review rules and the two briefs. One must: a bare `!` on the
runAsync result at stop_gate_test.dart:147. Two shoulds and three coulds are
recorded in the report, with the fixes; no code was changed by this review.

## Status row

gate3a wave8 review: 1 must (stop_gate_test.dart:147 `!`), 1 should (f1 report lacks part A and Summary), 3 could; open: the must and should go back to f1; the could items are for Claude to decide.

## Delete

- none
