# flow4b wave 4 review: f5

## Summary
Verdict: needs Claude (the brief's failing-first banner assertion cannot fail on the code as it was).
Counts: must 1 · should 1 · could 3.
1. City gate banner test (`city_stop_gate_pick_test.dart:249`) passes on the old code: `gate_banner.dart:73` already sets the headline to one row whenever `maxWhyLines` is set, and this job changes neither that file nor `city_stop_panel.dart:93`.
2. No test fails without the timer's `maxLines: 1` (`stop_seat_column.dart:89`), which the brief asked for.
3. The rig test's comment and bolts assertion are unclear or loose (`city_stop_local_shop_test.dart:186`, `:195`); its rule test should fail on the old code (by reading: old panel shows "Road is finished"), but that is not run.

## Findings
- **must** `packages/party_host/test/city/city_stop_gate_pick_test.dart:248-249` The headline `maxLines == 1` assertion holds on the code before this job, because `gate_banner.dart:73` gives one headline row whenever `maxWhyLines` is set, and `city_stop_panel.dart:93` is unchanged; the brief asked for a test that fails without the change → Claude decides: drop the claim or add a check that the job's own change needs (see the timer finding), and say in the report that this item is not failing-first.
- **should** `packages/party_host/lib/src/ui/stop_seat_column.dart:89` The timer `Text` now carries `maxLines: 1`, and no test reads the `stopTimer` widget to check it → add a widget test under `forEachLook`, in a new file or the existing stop view test, that asserts `tester.widget<Text>(find.byKey(const Key('stopTimer'))).maxLines == 1`; it fails without the change.
- **could** `packages/party_host/test/city/city_stop_local_shop_test.dart:186-187` The comment "a road of roadLength tiles, the Plaza included, less one tile is built here" is muddled → rewrite as: "The road has six tiles; five are built here, so the Plaza is the sixth."
- **could** `packages/party_host/test/city/city_stop_local_shop_test.dart:195` `lessThan(tileCost)` lets the bolts check pass for any value from 0 to 2; with the defaults (start 0, `saveBonus` 2, eight saves, builds of 3 and 2 tiles at 3 each) the value is exactly 1 → assert `equals(1)`, or compute it from the same inputs in the test.
- **could** `packages/party_host/lib/src/ui/city_stop_view.dart:51` The doc says "35%", which repeats `_minMapShare = 0.35` at `city_stop_view.dart:30`; a change to the constant leaves the doc wrong → keep as is, or name the constant in the doc.

## Decisions to confirm
- `stop_seat_column.dart:89`: the timer `Text` is capped at one line with the default overflow (clip), so a timer that used to wrap in a narrow column is now cut instead; the brief said "no layout change" and this is one. Why: the brief asked for it, and it is the measure's cap.
- `city_stop_panel.dart:2` (removed `dart:math` import): needed, since `math.max` was its only use; the brief said to change only the tilesLeft line.
- Rig test placed in `city_stop_local_shop_test.dart`, not `local_shop_panel_test.dart`: allowed by the brief; it covers the panel wiring, which is where the bug was.
- The banner test now runs in every look and all three frames (9 mounts per run): wider coverage, slower test.

## Could not check
- Test results: I did not run `tools/mine.sh`, `dart analyze` or any test; the "94 tests" and "passed" claims in `f5-report.md` are unverified here.
- Old-code behaviour of the rig test: derived from `local_shop_panel.dart:79` and the old formula (`max(0, 6 - 1 - 5)` = 0 → "Road is finished"), not run.
- The "local_shop_panel_test.dart cases (tilesLeft 0 and 3)" cited in `f5-report.md` self-check item 3: that file was not read.
- `run-findings.md`: its entries concern other jobs' files (`city_stop_mount_screen_test.dart`, s3–s5, wave2); none names f5.
- Wave 3 findings cited in the brief (`wave3-review-report.md`): not read; only what the brief states was used.
