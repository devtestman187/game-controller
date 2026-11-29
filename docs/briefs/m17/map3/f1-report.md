# map3 f1 report: slab side faces hung below the top

## Summary

The slab's side faces were drawn raised, not lowered. `project` subtracts height, so a positive depth
moved the lower diamond (tile slab) and the lower board corners (board slab) up the screen, behind the top.
Fixed by passing the depth as a negative height in both places. Added two tests per painter that fail on
the old code and pass on the fix. Colours, shapes and other draws are unchanged.

Changes:
- `city_tiles.dart` `_paintSlab`: `stage.diamond(cell, -_slabDepthShare)`.
- `city_painter.dart` `_paintBoard`: `_boardCorners(stage, -depthTiles)`; `_boardCorners` doc now says negative lowers.
- `city_tiles_test.dart`: 2 tests (below bottom corner = left face; above top corner = backdrop).
- `city_painter_test.dart`: 2 tests (below bottom vertex = board left face; above top vertex = not a face).

Test counts seen: `tools/mine.sh` before the fix: the 2 "below" tests FAILED (the 2 "above" guards passed,
as they should). After the fix: `OK 84 tests packages/party_host`, analyze clean, 4 files formatted.

Computed values (not read from pixels; from the geometry):
- Render at 960x540: unit = min(960/1920, 540/1080) = 0.5 px per design unit; a tile diamond is 60 px wide.
- Slab depth = 0.07 x 120 = 8.4 design units = 4.2 px. Board depth = 8.4 design units = 4.2 px.
- Tile probe below: bottom corner + (-2, +2) px, inside the left face. Expected colour `cityDarken(cream, 0.30)`.
- Board probe below: bottom vertex (455 px at y) + (-2, +2) px. Expected `cityDarken(board, 0.30)`.
- Tile above probe: top corner - 8 px, expected backdrop.
- Board above probe: top vertex (480, 65) px, probe at (480, 57) px.

Decisions:
- Probe below the corner at 2 px, not 8 px. The brief says "8 units below the bottom corner". At 0.5 px/unit
  that is 8 px, but the slab is only 4.2 px deep, so an 8 px probe lands below the slab on backdrop and would
  pass on the old code. 2 px sits inside the face and clear of its outline.
- Board "above the top vertex" is asserted as "not either side-face colour", not "backdrop". The static board
  paints a radial glow that reaches ~205 px above the centre, so the pixel there is glow, not backdrop.
- Tests go into the two existing test files, as the brief's `allow:` names them, although G9 says new tests
  go in a new file. Followed the brief; see Questions.

## Self-check (review-rules part A)

1. Host setups: the change is in the static city painter used by all hosts; the tests run it on the 960x540 TV-sized stage.
2. Kept state: none added; no state starts or ends. The static board is still built once per size.
3. Combinations: no new state; pause, away, get-ready, dropped link, results and leave do not touch the slab paint.
4. Only the four allowed files plus this report changed.
5. Nothing overstepped.
6. Looks: the fix applies to the tile look and the board look, which both draw through `CityStage`; the tests
   use one size (960x540) with the TV-equivalent stage. Not run at phone sizes; the slab depth is in design
   units, so it scales with the stage.

## Hand-over

Four files changed as listed above; this report. `tools/mine.sh` passes. Not checked on a device.

## Commit message — a draft

Fix slab side faces hanging below the top in the city art

The slab and board side faces were drawn with a positive depth, which
project() treats as raised, so they rose behind the top diamond. Pass the
depth as a negative height in _paintSlab and _paintBoard. Add probes below
the bottom corner, which fail on the old code, and above the top corner.

## Status row

map3 f1: slab and board side faces now hang below the top (fixed, tested). Open: device check of the look; the new tests sit in the existing test files, not a new file, as the brief named.

## Delete

- none

## Questions

1. G9 says new tests go in a new file; the brief named the existing `city_tiles_test.dart` and `city_painter_test.dart`. I followed the brief. Confirm, or ask for a split.
2. The brief's probe depth is "8 units below"; at this scale the slab is 4.2 px deep. I used 2 px. Confirm the brief meant design units inside the slab, or that a deeper probe is wanted.
3. The "above the board top vertex" check asserts not-a-face, not backdrop, because of the glow. Confirm that is acceptable.
