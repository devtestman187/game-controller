# Wave 1 review: c1 (map3 scene seats, seated lanes, Bolts strip)

## Summary
Verdict: **needs Claude**. Commit a932a6cc (c1) is otherwise on brief and its test values check out by reading.
Counts: must 3, should 3, could 2.
Top three:
1. Three new constructors take six named parameters, over the five-parameter limit (guidelines §3): CityRoadScene, CityTokenScene, CityScene.
2. Token colour is chosen by slot but the badge by seat, so at 7–8 players a colour and a number can belong to different tokens.
3. A lane with built tiles but no token is dropped from `roads`, so its built tiles vanish from the overlay; the report does not list this.

## Findings
- **must** packages/party_host/lib/src/city/art/city_scene.dart:64 `CityRoadScene` takes six named parameters (roadId, seat, roadLength, builtTiles, isComplete, isSeated), over the limit of five (guidelines §3) → group the road's counts into a value object, or Claude waives the rule in writing.
- **must** packages/party_host/lib/src/city/art/city_scene.dart:97 `CityTokenScene` takes six named parameters (playerId, slot, seat, centre, absent, badgeNumber), over the limit of five (guidelines §3) → same choice as the road.
- **must** packages/party_host/lib/src/city/art/city_scene.dart:179 `CityScene` takes six named parameters (it had five before c1), over the limit of five (guidelines §3) → same choice; the brief's field list should be revised with it.
- **should** packages/party_host/lib/src/city/art/city_overlay_painter.dart:57 colour uses `token.slot` (via `cityTokenColour`, city_tokens.dart:45) but the badge uses `seat` (city_scene.dart:262), so at 7–8 players a seventh joiner on seat 0 gets the grey tray colour and no number → pass `token.seat` to the colour too (a painter change, so Claude's call), and fix the doc at city_scene.dart:24, which says "seats get a colour" when the code colours by slot.
- **should** packages/party_host/lib/src/city/art/city_scene.dart:231 `_roadsOf` skips an unseated lane even when `tilesBuilt` says it has built tiles, so `_paintBuiltTiles` (city_overlay_painter.dart:41-43) never draws them → confirm from the rules whether a lane's tiles outlive its token; if they do, keep lanes with built tiles in `roads` and add a test.
- **should** packages/party_host/lib/src/city/art/city_scene.dart:262 two tokens on one road get the same seat, so the same badge number (`_tokenOf`, line 254) and the same strip seat (`_stripOf`, line 295); no test covers it → confirm whether the rules allow two tokens on one road; if yes, say so in the badge doc and add a test.
- **could** packages/party_host/lib/src/city/art/city_scene.dart:310 strip ties on Bolts and seat (two players on one road, equal Bolts) are ordered by the sort alone, not fixed → add a `playerId` tie-break (the worker's question 3).
- **could** docs/briefs/m17/map3/c1-report.md:11 says "7 new tests", but the diff of city_scene_test.dart adds eight `test(` blocks (two players, five players, late join, seats 0–7, badge, strip order, strip empty, gate) → correct the count to 8 (and line 47 likewise).

## Decisions to confirm
- Lanes with built tiles but no token are hidden (c1-report decision not listed): safe only if tokens never leave a road in play; see the should finding at city_scene.dart:231.
- `badgeNumber` moves from slot to seat (brief item 2): at 7–8 players the number and the colour now come from different orders; see the should finding at city_overlay_painter.dart:57.
- `cityColouredSlots` keeps its name but now reads as seats in its doc while the painter still uses slots: the name and doc disagree with the code.
- Two players on one road share a seat (not in the report's decisions): see city_scene.dart:262.
- Seats come from `cityRoadIds` while the corner count comes from `snapshot.rules`: both match the standard rules today; a non-standard rules set would split them (the worker's question 5). Safe for now.
- New tests were added to the existing `city_scene_test.dart`, as the brief names; the test rule asks for a new file for new tests. Confirm the brief wins.
- The overlay test's `_road` passes `isSeated: true` and `_token` passes `seat: slot` as fixed values; the painter reads neither field, so these are safe.

## Could not check
- Test results: the c1 report's `OK 121 tests` and "analyze clean" were not re-run here (read-only job); run.log has no test output for c1, only the commit line.
- "Fails on the old code": the new tests use fields the old code does not have, so they cannot compile against it; the reason each would fail on the old logic (e.g. badges all null for slots 0–3) is shown by reading, not by a run.
- `city_frame_test.dart` and `city_painter_test.dart` were not run by the worker and are outside the allowed files. Grep shows no construction of the changed classes outside the two named files, so no compile break is expected, but their assertions on roads and badges are unverified.
- Whether tokens can leave a road, and whether two tokens may share a road: the game rules were not read, so the two should findings on those are open questions.
- `docs/briefs/m17/map3/run-findings.md` does not exist, so there are no "passes on the old code" entries to check.

## Commit message — a draft
none (review only: no code or document is committed by this job; the findings above are for Claude's fixes)

## Status row
map3 wave1 review of c1: reviewed a932a6cc; needs Claude: 3 must (six-parameter constructors), 3 should (colour vs badge order, hidden lane tiles, shared seat), 2 could. Open: those fixes; c1-report says 7 tests, the diff has 8.

## Delete
- none
