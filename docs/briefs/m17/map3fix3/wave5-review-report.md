## Summary
needs Claude
Counts: must 1 · should 6 · could 5
1. Tests-first and passes-on-old-code are not evidenced: the report says the new tests were not run against the old table (anchors2-report.md:19), and run.log has no pass/fail for them.
2. Hanging plank does not follow the side (city_gate_art.dart:142), which brief item 1 asked for; the report defers it as a question.
3. The "replay" test reuses the search's own helpers (gate_anchor_search_test.dart:102-133, :343), so it is not an independent check of the head test's rules.
Report miscounts: 8 entries are over 300 units, not 7 (cog-hill 2 at 309 is flagged in anchors2-listing.md:5).

## Findings
- **must** docs/briefs/m17/map3fix3/anchors2-report.md:19 The brief required the new side test and the search-vs-head-rule test to be written first and run; the report says the table was not checked against the old code and run.log holds no result for them, so a test that passes on the old code cannot be ruled out → run both new tests on the pre-job table and the old pole placement and record the failing output, or report the gap.
- **should** docs/briefs/m17/map3fix3/anchors2-report.md:12 says 7 entries are over 300 units (also :28 and :31), but anchors2-listing.md:5 flags cog-hill 2 at 309 as well, so there are 8 → change the count to 8 and list cog-hill 2 in the report.
- **should** packages/party_host/lib/src/city/art/city_gate_art.dart:142 `_paintHangingPlank` takes only the diamond, so the plank never follows the side, although brief item 1 says the plank follows it → pass `side` in and mirror the plank's hanging edge, or get the owner's decision that it stays centered.
- **should** packages/party_host/test/city/art/gate_anchor_search_test.dart:343 `_clashesOn` (the "replay" of the head test) uses the search's own helpers `_circleHitsRect`, `_rectHitsPolygon`, `_roofZone`, `_hull` (:102, :118, :138), so a bug in one of them would hide in both → keep the replay's geometry independent (or replay the parked head test's rules as brief item 3 says) and say so in the test doc.
- **should** packages/party_host/test/city/art/gate_anchor_search_test.dart:161 `_pillSize` measures the pill with the test's default font, while the app draws the label in `ToyType.frame.body` (city_gate.dart:150); no check of the real font or "whichever is wider" was made (brief item 2d) → add a case that measures with the app font, or record it as not done in the report.
- **should** packages/party_host/test/city/art/city_gate_test.dart:354 the side test recomputes the production rule (`previousDx > 0 ? -1 : 1`), so it mirrors the code and cannot find a wrong rule that agrees with itself → assert a fixed expected side per road and tile from the screen geometry instead, or rely on the own-head test (:335) and drop this one.
- **should** packages/party_host/test/city/art/city_gate_test.dart:444 `colourGap` (also :477) and the comment "colour" at :43 stay in a file this job touched; brief item 5 asks for US spelling there → rename to `colorGap` and "color".
- **could** packages/party_host/test/city/art/gate_anchor_search_test.dart:343-409 `_clashesOn` is 66 lines, over the about-40 function guideline, and the file is 437 lines with search, generator, replay and tests → move the generator and the replay into a sibling support file.
- **could** packages/party_host/test/city/art/city_gate_test.dart:30 the comment says 30 x 1.24 "rounded up", but 30 x 1.24 is exactly 37.2; `_tokenRingUnits` (:29, 37.0) already names the ring → state the exact product and derive the value from cityTokenHeadUnits and cityRingRadiusShare.
- **could** packages/party_host/test/city/art/gate_anchor_search_test.dart:48 `_gateArtBox` hand-copies the pole and sign numbers from city_gate_art.dart, so a change to the pole would not reach the replay's pole box → derive the box from the lib constants or from cityGateSignPoints.
- **could** packages/party_host/test/city/art/gate_anchor_search_test.dart:171 and :375 repeat the same own-road head selection → one helper used by both.
- **could** packages/party_host/test/city/art/gate_anchor_search_test.dart:253-261 the phone column equals the standard one in all 80 entries (anchors2-listing.md), so the phone-only branch never changes the output → say so in the report, or remove the branch.
- **could** packages/party_host/test/city/art/gate_anchor_search_test.dart:356 local `gateCentre` is British spelling in code this job wrote (also :393) → rename to `gateCenter`.

## Decisions to confirm
- packages/party_host/lib/src/city/art/city_gate_art.dart:62 `_signSideOn` finds a gate's side by scanning every road's tiles for the cell, because city_gate.dart is outside the job's allow list. Passing roadId from `paintCityGate` would be simpler; the report says so (Q1), but the change needs Claude's approval.
- city_gate_art.dart:142 the hanging plank was left on the middle (report Q2); the brief asked for it to follow the side, so this is a scope decision.
- gate_anchor_search_test.dart:416 when GATE_ANCHORS_WRITE is set, `main()` rewrites the committed table and returns, so no test runs in that process; a stray environment variable would overwrite the table silently. Accepted by the brief, but it should be known.
- Eight entries stay over 300 units (cog-hill 2 at 309 included); the owner should accept them or ask for a new layout.

## Could not check
- The report's "16 tests pass" from tools/mine.sh: run.log has no result line for this job; I did not run tests (reviewer job, read only).
- Whether the new side and replay tests fail on the old code (needs a run on the old table).
- Whether the real app font is wider or narrower than the test's default font.
- The parked head test (`/e/AI/game-controller-m17-jobs/flash-20261129-154612-1595/.../city_gate_head_test.dart`) is in another worktree and was not read, so the replay's legality rules were compared only with the brief's list.
- Whether cityBadgeRect's size scales with headRadius in a way the stage-unit conversion at gate_anchor_search_test.dart:157 relies on.
