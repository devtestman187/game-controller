## Summary

- Verdict: small fixes
- Counts: must 2, should 3, could 3
- Top 1: the board's side faces are drawn upward, inside the top, so the slab shows no depth (city_painter.dart:133).
- Top 2: no test would fail if the side faces were missing (city_painter_test.dart:309-352).
- Top 3: the glow is clipped to the stage rectangle and leaves a visible seam on phone portrait (city_painter.dart:125).
- The s1 report's "two side faces" claim is false as the code stands.
- Scope: `paintStatic` stays within the brief's items 1-4; no file outside `allow:` changed.

## Findings

- **must** packages/party_host/lib/src/city/art/city_painter.dart:133 `_boardCorners(stage, depthTiles)` passes a positive height, and `project` raises by height (city_grid.dart:148), so the "lower" corners sit 8.4 units above the top; the faces (139-150) lie inside the top diamond and the tiles (159-160) cover them → call `_boardCorners(stage, -depthTiles)` so the faces hang down, and say "down" in the doc at line 164.
- **must** packages/party_host/test/city/art/city_painter_test.dart:309-352 No test fails without the side faces; the two probes at (100,500) and (860,500) are outside the board in any version → add a test probing (285, 359.5) for `cityDarken(CityPalette.board, 0.30)` and (675, 359.5) for `cityDarken(CityPalette.board, 0.46)`, the faces' midpoints at 960x540 (the edge midpoints are at y 357.5, the faces 4.2 px deep); on the current code both read backdrop.
- **should** packages/party_host/lib/src/city/art/city_painter.dart:123-125 The glow is clipped to `stage.rect`, and where that rect's top or bottom edge lies inside the glow radius the gradient stops with a seam: at 360x640 the rect top is y 218.75, the centre y 320, the radius 0.62 x 206.5 = 128.0, so the edge reads 79% of the way out, about 21% of the glow left → make the glow reach the backdrop at the rect edge, or accept the seam after a device check (see Decisions).
- **should** packages/party_host/lib/src/city/art/city_painter.dart:1-4 The library doc says the layer draws "road lanes", but roads are now only in the overlay → name what the static layer draws: districts, trees, the Centre Plaza, the glow and the slab.
- **should** packages/party_host/lib/src/city/art/city_painter.dart:69-70 The doc on `board` ("The districts to draw.") is false: `paintStatic` no longer reads `board`, which now only drives `shouldRepaint` (line 184) → say it is kept for the constructor and not read for drawing; remove it in a later job.
- **could** packages/party_host/lib/src/city/art/city_painter.dart:40 `_rightFaceDarkenShare` has no doc comment of its own; the comment at line 38 covers only the left-face name → give it its own one-line doc.
- **could** packages/party_host/test/city/art/city_painter_test.dart:361 `_staticPixels` never disposes `image` (line 361) → call `image.dispose()` after reading `data`.
- **could** packages/party_host/test/city/art/city_painter_test.dart:96 The new static-board tests use `_look()` (menu look only); the palette colours are constants, so the look does not change them, but the self-check should say so under rule A6.

## Decisions to confirm

- The new tests are in `city_painter_test.dart`, not a new file: the brief names that file, the guidelines (G9) ask for a new file, and the worker asked in its Questions 1; Claude decides which rule wins.
- The glow radius reading (62% of the stage's half diagonal, clipped to the stage) and the seam it causes (finding 5): the brief says "spare bands stay backdrop", so the clip is per the brief, but the seam is not.
- The Plaza probe is the fountain pool (sky), not the Plaza centre the brief named: the pool probe is the stronger check; accept if the owner agrees.
- The Cog Hill probe is the roof at (0.75, 0.25) with an exact lightened colour, not the house cell (0,0) "not backdrop or board": stronger; accept.
- `CityPainter.board` is kept though `paintStatic` no longer reads it, because the brief keeps the constructor; it is a dead parameter under the guidelines' leftovers rule until a later job removes it.

## Could not check

- The "5 of 5 failed on the old code" claim: no runner evidence exists (`run-findings.md` is absent), and I ran no tests.
- The report's `tools/mine.sh OK` and "181 tests pass" claims: not re-run.
- The look: the glow, the slab colours, the seam and the lamp pole's place over the roof need a device check at 1200x540, 960x600, 960x540 and a phone.
- Self-check, by reading: A2 holds (dispose at `city_painter.dart:268-272`), A4 holds (three files in the diff stat), A3 "not applicable" holds (`paintStatic` reads no game state); A1 names the existing test at `city_painter_test.dart:274`, which I did not run.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

No commit: this review job changes only its report.

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

map3 wave3 s1 review: needs fixes before sign-off: side faces drawn upward (city_painter.dart:133) with no test for them, glow seam on phones; open: Claude's calls on the test file location and the glow radius.

## Delete — the files to delete, one `- path` line each (only files you may change), or `- none`. You can't delete files: the script deletes these after you finish.

- none
