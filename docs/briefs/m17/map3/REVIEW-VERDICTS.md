# wave 1 verdicts (c1)
- CityRoadScene/CityTokenScene/CityScene six parameters - invalid: they are pure scene value objects (guideline 43 wants one past 5); waived by the driver, the class is the value object. closed
- colour by slot vs badge by seat - minor: the overlay painter is rewritten in wave 3 (o1) and colours by seat there. closed (o1 brief item)
- lane with built tiles but no token dropped - minor: a token never leaves its road, a lane exists only through its token. closed
- two tokens on one road share a seat - minor: rules give one road per player (assignStarts). closed
- strip tie-break by playerId - trivial, to fix in wave 3 with the strip. closed
- report says 7 tests, is 8 - invalid (report text)

# wave 2 verdicts (p1 p2 b1; reports wave2-review-report.md, wave2-b1-review-report.md)
- city_tiles.dart:139 side faces raised, not hung (and the same bug in city_painter.dart _paintBoard from s1) - must (real, seen in the code: project() subtracts height) - f1
- city_props_test.dart:130 lamp test passes without the lamp - must - f2
- city_props.dart:248 magic 16 - must - f2
- b1 city_marks_test only TV look - must - f2 (add the menu look and one phone-frame case)
- paintCityStrip / paintCityTile six parameters - invalid for a fix job: waived by the driver (canvas, stage and look are the painter context; guideline 43 wants a value object past 5, recorded as a known exception in REPORT.md) - closed
- city_marks _boltUnits 36 and sticker drop 4 not in report; text floor test; 9-card cap; redundant isEmpty guard; fills not from look; "M17 map3 b1" in a doc comment; tiles_test `!`, image dispose, _renderSize, tree look.shade, duplicated _polygon, 0.5 literals, test name - minor: docs/code-health.md (cap check, floor test, and the doc-comment label are done by f2 if cheap: f2 does the floor test and the cap assert)
# wave 3 verdicts (s1 g2) - end-of-run review will judge them; known: g2 marker lifted to 115 units and below the tile in the board's lower half (spec said 75 above) because 75 cannot clear a token head (57 above its tile) or the Centre Plaza name; reported as a deviation
# wave 3-4 verdicts (REVIEW.md, run review)
- phone names not wired (city_map_view.dart:94) - must - m1: phone = physical tile width (120*unit*pixelRatio) < 60 px (TV 120, tablet 80, phone 40); decided by the driver from the owner's "3A Plaza-only names on the phone host"; no host-frame flag exists
- CityOverlayPainter six parameters - must - m1 groups minTokenDiameter, phone, pixelRatio into one value object (own file art/city_paint_spec.dart or inside overlay file)
- gate lift 115 covers a token head on a tile 2 steps back - invalid: a token stands on index tilesBuilt-1 and the gate on index tilesBuilt (next unbuilt tile), so only the previous tile (or the same tile at 0 built) can carry a token; the test cut is written into the test doc and the spec (g3). Open for owner: lift 115 vs spec 75 is a recorded deviation
- gate _tick bare numbers - must - g3
- gate test cut - invalid (see above); g3 documents it
- gate marker fill pixel asserts, marker doc wording - should - g3
- tiles_test 8px probe / marks_test 12px names real rule / overlay test name 40 tiles - should - g3 (g3 also allows these tests)
- painter docs (lanes, board param), leftover consts removal - should - m1; glow seam - minor, docs/code-health.md
- 120-column comments in city_scene.dart:223, city_map_view.dart:21 - trivial - m1 (map_view) / driver (scene)
- lamp test never run against a lamp-less paint, g2-report update, spec :49 - should - REPORT.md (spec updated by the driver at the end)
