## Summary
Verdict: small fixes
Counts: must 0 · should 4 · could 2
1. The 24 px rule is tested only on the test's own helper, not on a card in the panel (city_stop_gate_pick_test.dart:172).
2. The two unchanged cases now run at 800x360 / scale 0.667, not 1200x540 / scale 1.0, so their meaning changed (city_stop_gate_pick_test.dart:242).
3. f3-report.md has no review-rules part A self-check.

## Findings
- **should** packages/party_host/test/city/city_stop_gate_pick_test.dart:172 The 24 px rule is checked only on the test's own helper `_isTapTarget` (lines 172-175), so the test passes whatever the panel does, and the brief's "a 24 px card must fail it" is not shown on a card → Drive a 24 px `LocalShopCard` through the same `getRect` check in the panel, or rename the test so it says it checks only the helper.
- **should** packages/party_host/test/city/city_stop_gate_pick_test.dart:242 The "nobody picking" case (and the "no choices capability" case at :228) now mounts `_frames.first.device`, which is 800x360 at scale 0.667 instead of the old 1200x540 at scale 1.0, while the brief says keep the cases' meaning and the report says "as before" → Pass `Size(1200, 540)` to those two cases, or write the change down in the report.
- **should** docs/briefs/m17/gate3a/f3-report.md:17 The report has no review-rules part A self-check (host setups, kept state, state combinations, folder, stop, every look), which every job's report owes; it has only Checks and Questions → Add the six part A lines, one each, naming the test that shows each.
- **should** packages/party_host/test/city/city_stop_gate_pick_test.dart:30 The doc comment runs past 120 columns, which the guidelines set as the limit and `dart format` does not wrap → Rewrap the comment to 120 columns.
- **could** packages/party_host/test/city/city_stop_gate_pick_test.dart:40 `_scaleToleranceFactor` is an absolute tolerance in scale units, not a factor → Rename it to `_scaleTolerance`.
- **could** packages/party_host/test/city/city_stop_gate_pick_test.dart:42 The doc on `_minTapDp`/`_toleranceDp` says the tolerance covers "the rounding of the scale", which the tap check no longer applies since it no longer multiplies by the scale → Reword it to say the tolerance covers rounding in dp only.

## Decisions to confirm
- Brief item 2 says "dp = px / scale"; the job does not divide (`_isTapTarget`, line 171). The reason given holds if the harness keeps dpr 1 (packages/party_host/test/support/host_harness.dart:84) and the rect is already in dp after the FittedBox; the owner should confirm this reading of the brief.
- The device sizes are now 800x360, 1280x800 and 1920x1080 (lines 33-37), so the frame comes from the real HostFrame. The brief asked for the scales; the device sizes are the job's own choice.
- Beyond the brief: a frame-size assertion (lines 191-192) and the helper test (lines 171-177). Both are small; keep them or drop them.

## Could not check
- Whether the new panel-level assertions fail on the pre-f3 code: no test run here. run.log:154 shows only "result 0" for f3.
- The "6 tests PASS" and mine.sh claims in f3-report.md: no output is in the file to check.
- Whether the old `rect.height * scale` check fails on the old panel: needs a run.
- Guidelines: read through the worker extract, not in full; the testWidgets body (about lines 181-222) was not judged against the function-length rule.
