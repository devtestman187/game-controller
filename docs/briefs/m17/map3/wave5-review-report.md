# map3 wave 5 review (g3 and m1)

## Summary
Verdict: needs Claude
Counts: must 1 · should 5 · could 5
Top three:
1. The gate's containment test passes on the code without the vertical clamp, so the brief's tests-first requirement is not met (city_gate_test.dart:212).
2. The below-tile test pins nine known pill overlaps as the expected result instead of failing on them (city_gate_test.dart:43, :244).
3. The "equal specs" check in the overlay test uses one const instance, so it would pass even if `CityPaintSpec ==` compared identity (city_overlay_painter_test.dart:284-286).

## Findings
- **must** packages/party_host/test/city/art/city_gate_test.dart:212 The stage-containment test passes without the vertical clamp (g3-report says so; the brief required the clamp test to fail first), and run.log:136 says city_gate_test.dart fails on the old code without naming the test → make a test that fails on the pre-clamp `_markerRect` (an edge-row gate whose pill rises above the stage) and name in the report which test the runner's tests-first check saw.
- **should** packages/party_host/test/city/art/city_gate_test.dart:244 The below-tile test passes with nine known pill-over-tile overlaps listed in `_knownBelowTileCovers` (:43-53), so it asserts the defect rather than failing on it, and the brief's "does not intersect" requirement is not enforced → keep the list out of the pass path (a tracked failing test or a fix) and let Claude decide which.
- **should** packages/party_host/test/city/art/city_overlay_painter_test.dart:284 The equal-spec check reuses one `const spec` instance, so it passes even if `CityPaintSpec.==` were identity → build two equal, distinct specs (`CityPaintSpec(phone: true, pixelRatio: 2)` twice) and assert `isFalse`; add a hashCode check.
- **should** packages/party_host/lib/src/city/art/city_paint_spec.dart:15 `final bool phone;` is a boolean that does not ask a question (guideline naming rule) → rename to `isPhoneHost` in the spec, `city_overlay_painter.dart:184-195`, and the tests that read `spec.phone` (city_overlay_painter_test.dart, city_map_view_scale_test.dart:138-142).
- **should** docs/briefs/m17/map3/g3-report.md:1 and docs/briefs/m17/map3/m1-report.md:1 Neither report has the review-rules part A self-check (host setups, kept state, state combinations, folder, stop, looks) → each worker adds the six lines, with the test that shows each one, before the next job.
- **should** packages/party_host/test/city/art/city_map_view_scale_test.dart:133 The phone-host test sets the HostFrameInfo scale to 0.667 with devicePixelRatio left at 1, not devicePixelRatio 0.667 as briefed, so the `View.of(context).devicePixelRatio` term in city_map_view.dart:78 is never exercised → add one case with a device pixel ratio of 0.667 (or 2.0), or record it as a decision.
- **could** packages/party_host/test/city/art/city_gate_test.dart:212 The three pure geometry tests (:212, :244, :275) take a `tester` they never use and run under `testWidgets` → use `test(...)` for them.
- **could** packages/party_host/test/city/art/city_gate_test.dart:38 `_stickerDropUnits` is a copy of the private `city_gate.dart:53` constant, so a change in the lib would silently skew the containment check → export the constant from a lib file, or derive the shadow from the painter's drawn pixels.
- **could** packages/party_host/lib/src/city/art/city_gate.dart:200 The private `_markerRect` doc still describes only the horizontal push and does not mention the stage clamp that cityGateMarkerRect's doc now does → add one sentence.
- **could** packages/party_host/lib/src/city/art/city_map_view.dart:24 `cityTileDesignUnits` (:24) and `cityPhoneTileMaxPx` (:28) are public but only this file uses them → make them private (`_`), per "export only what callers need".
- **could** packages/party_host/lib/src/city/art/city_gate.dart:357 The file is 357 lines, over the ~300 target (under the 380 limit); the wave added about 20 lines → note it as tech debt in code-health.md, or split the tick and plank painters into their own file when next touched.

## Decisions to confirm
- g3: the below-tile pills on Pepper Park reach nine house or road tiles (list at city_gate_test.dart:43-53). The job left them in place and pinned them; the coordinator asked for no overlap. Confirm the fix is for a later job.
- g3: the vertical clamp is kept as a guard that changes nothing today, with no failing test. Confirm this is accepted, given the brief's tests-first rule.
- m1: from this change the phone host shows only the Plaza name, because the cut is 120 × unit × pixel ratio < 60 (city_map_view.dart:110). This is the owner's 3A decision; the 60 px cut on real phones has not been checked.
- m1: the phone test uses the frame scale, not device pixel ratio (report Q2). Confirm that is acceptable.
- m1: the renamed 8-player overlay test (city_overlay_painter_test.dart:166) keeps its old body, which already checked two lanes; the rename corrects the title and loses no coverage.

## Could not check
- I ran no tests, `dart analyze` or `dart format`; the review is by reading the diff and the runner log.
- Whether the vertical clamp changes any pill on the real frames: the report's "no-op" claim is not checked here.
- Which test in city_gate_test.dart the runner's tests-first check (run.log:136) saw fail on the old code.
- Whether g3 and m1 ran dart analyze and format: neither report states the result, and I did not find a runner line for it.
- Whether the 60 px phone cut is right on a real device.

## Commit message
map3 wave5 review: findings for g3 and m1 (report only)

Review of the g3 and m1 commits against the coding guidelines, the review
rules and their briefs. Writes docs/briefs/m17/map3/wave5-review-report.md
only; no code changed. Findings: the containment test does not fail without
the vertical clamp; the below-tile test pins nine known overlaps; the
equal-spec check does not exercise ==; CityPaintSpec.phone is not named as a
question.

## Status row
wave5 review (g3, m1): done, needs Claude; open: containment test passes without the clamp (must), known below-tile overlaps pinned, spec equality untested, `phone` boolean name, missing part A self-checks.

## Delete
- none
