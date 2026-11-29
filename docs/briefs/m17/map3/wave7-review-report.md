## Summary

- Verdict: small fixes
- Counts: must 0 · should 2 · could 3
- 1. The vertical-clamp removal is justified by three frames only, but the code comment says "any frame" (city_gate.dart:207-208).
- 2. A bare `4` in the new painter test (city_painter_test.dart:173) breaks the magic-number rule.
- 3. The new HUD cases test only a helper that lives in the test file (city_painter_test.dart:135), so they cannot fail on a lib regression.

## Findings

- **should** packages/party_host/lib/src/city/art/city_gate.dart:208 The comment says no tile on "any road or frame" leaves the stage vertically, but the containment test checks only the three frames in `_frames` (city_gate_test.dart:72-76), and the map is also drawn at 360x640 (city_painter_test.dart:47, 224-225), which the gate test never checks → add that frame to `_frames` and rerun the containment test, or name the three frames in the comment.
- **should** packages/party_host/test/city/art/city_painter_test.dart:173 `4` is a bare magic number in `4 * stage.tileWidth` → name it, e.g. `const _farTiles = 4;` with a dartdoc line on why the room sits outside the Plaza diamond.
- **could** docs/briefs/m17/map3/f3-report.md:3 "no pill leaves the stage vertically" holds only to the test's `_edgeSlackPx = 0.001` logical px (city_gate_test.dart:34), so the bound is not exact → add "to 0.001 px" to the claim.
- **could** docs/briefs/m17/map3/f3-report.md:16 A6 (look) is not answered: it says only that the pill is sized in stage units → add "not affected: `cityGateMarkerRect` takes no look input", which is what makes the answer true.
- **could** packages/party_host/test/city/art/city_painter_test.dart:174-175 Both new expectations exercise `_diamondTouches` (city_painter_test.dart:135), a test-side helper, not the lib HUD-overlap code → if the brief meant the lib check, point the cases at it; otherwise confirm that the helper is the intended subject (see Decisions).

## Decisions to confirm

- Removing the vertical clamp (city_gate.dart:202-211): the vertical guard is now only the containment test. A future lift change or a portrait frame would move a pill out with no clamp to catch it. Owner to confirm that is acceptable.
- The negative case's offset of 4 tile widths (city_painter_test.dart:173) was chosen by the worker; the brief did not give it.
- The f3 report has no Decisions section; the clamp removal appears only in its Summary, so a reader of the report alone would not see it as a decision.

## Could not check

- Whether a pill leaves the stage on the 360x640 portrait frame: not run; the test does not cover it.
- The report's "7 of 7 passed with the shift neutralised" and "mine.sh OK, 77 tests": not re-run. `city_gate_test.dart` has 7 tests (grep count), which matches. `run-findings.md` has no f3 entries.
- The f3 brief asked for `dart analyze` and `dart format`; the report cites only `tools/mine.sh`. Not re-run.
- Outside this job: docs/briefs/m17/map3/city-map-spec.md:49 says the pill sits 75 units above the tile; the code uses 115 (city_gate.dart:50). The job did not touch that doc, so not judged.

## Commit message — a draft

map3 w7 review: findings on f3 (report only)

Review of the wave-7 f3 job against the coding guidelines, review rules
and its brief. Changes only this report. Two should findings: the
vertical-clamp comment claims more frames than the containment test
checks, and a bare 4 in the new HUD test. Three could findings are
listed in the report.

## Status row

map3 wave7 review (f3): report written, verdict small fixes (0 must, 2 should, 3 could); open: portrait-frame coverage of the gate test, named constant for the 4 in the painter test.

## Delete

- none
