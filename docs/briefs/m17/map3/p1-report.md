# map3 p1 report: city_tiles.dart, the iso road tile and the Centre Plaza

## Summary

- New `packages/party_host/lib/src/city/art/city_tiles.dart`: `paintCityTile` (built and unbuilt slab tile, optional stud), `paintCityPlaza` (nine cream tiles back to front, then the fountain), and `cityPlazaFountainCell` (6, 6).
- New `packages/party_host/test/city/art/city_tiles_test.dart`: six pixel tests on a 960x540 render.
- Nothing else changed. No painter, layout or scene file was edited, and nothing imports the new file.
- `tools/mine.sh` passes: format, analyze of `packages/party_host` (no findings), and the six new tests (`OK 6 tests`).
- Tests-first: exempt, new file, no base behaviour to pin. The tests were written with the code, so they were not run against the code as it was before; there was no earlier code to run them on.

## Decisions

- Slab: top diamond from `stage.diamond(cell)`, the side faces from `stage.diamond(cell, 0.07)` (0.07 tile heights = 8.4 units). Left face is the top darkened 30%, right face darkened 46%, both outlined in ink.
- Outline: `max(1.4 * stage.unit, 1)` screen pixels, in `look.colors.ink`. The top, stud and fountain bodies go through `toyShape` with `shade: look.shade`, like `city_painter.dart` does for its tiles.
- Built centre line: dashed tan line from `project(gx, gy + 0.5)` to `project(gx + 1, gy + 0.5)`, drawn with `paintDashedEdge`.
- Tray inset: the diamond's corners scale about the tile centre by `1 - 2 * 0.09` = 0.82. So the inset is 0.09 of the tile's width along each axis. The brief's "inset 0.09 of the diamond" could also mean something else; this is the reading I took.
- Plaza order: cells are walked by gx + gy and filtered with `isCityPlazaCell` from `city_grid.dart`. The grid's own range is used, so no second copy of 5..7 exists in the new file.
- Fountain: ring 84x42 units (tan), pool 66x33 (sky), pillar 12 wide, 36 tall (paper), star outer radius 16 units with inner corners at 0.4 of that and four points (gold). Each piece is centred on `stage.centreOf(cityPlazaFountainCell)`; the pillar rises from there and the star sits on its top.
- Every size is a named constant with its unit in the name. The stage-to-pixel conversion uses `stage.unit`, so the drawing scales with the screen.

## Test values (computed from the stage, all at 960x540 with `CityStage.fit`)

- Stage: `unit` = min(960/1920, 540/1080) = 0.5, origin (0, 0). One tile diamond is 60 px wide, 30 px tall; slab depth 4.2 px.
- Test cell (2, 2): centre x = 960 units * 0.5 = 480 px; centre y = (130 + (2.5 + 2.5) * 30) units * 0.5 = 140 px. Probe 8 px above the centre: (480, 132).
- Built probe colour expected cream FFEFD0 within 24 channel steps (`_colourTolerance`). Passes.
- Unbuilt probe expected luminance < 0.3 (tray 3D3592). Passes.
- Stud: stud colour `cityPlayerColour(0)` (Blue 2E9BF0) expected at the exact centre within 24 steps. Passes.
- Built vs unbuilt probes differ. Passes.
- Plaza: eight cells other than (6, 6) probed 8 px above their centres; each luminance > 0.5 (cream). Passes.
- Fountain star: the centre of the fountain cell (480, 260 px) minus 18 px (36 units * 0.5) = (480, 242). Expected gold FFD23F within 24 steps, and more than 24 steps away from cream. Passes.
- I did not print the raw pixel values, so the tests show "passes within tolerance", not the exact colours. The tolerance of 24 is a guess set so the shader-less fallback shading does not fail the check.

## Checks run

- `tools/mine.sh`: first run failed on one analyzer info (`avoid_redundant_argument_values` on `toByteData(format: rawRgba)`). Fixed by removing the argument, which is the default. Second run: `OK 6 tests packages/party_host`, `RESULT: ok: 2 file(s) formatted, 1 package(s) analyzed, 1 package(s) tested`.
- `tools/check.sh` was not run, as asked.

## Self-check (review-rules part A)

1. Host setups: nothing is wired in yet, so no host setup draws this file. Shown by the test file only drawing on a bare canvas. The TV look (`tv: true`) is what the tests use; no phone or tablet render is tested.
2. Kept state: none. The file holds no state; the tests build their own canvas each time.
3. Combinations with pause, away, "Get ready", dropped link, results, leaving: not applicable; no widget or state is added.
4. Folder and allow: only the two allowed `.dart` files were created; this report is the third allowed file.
5. Stop: none needed, apart from the parameter count question below.
6. Looks: the tests cover the TV look only. There is no widget and no fixed pixel height, so there is no menu-look check to run.

## Questions

1. `paintCityTile` has six parameters: canvas, stage, cell, look, `built`, `stud`. The rules say at most five, with a value object beyond that. I kept the signature the brief gives, because the brief is the source of truth for the API. If you want the value object, say so; it would be a `CityTile` (cell, built, stud) and a change to the signature the brief fixes.
2. The phone look is not tested here. Items 1 and 6 of part A are only covered for the TV look. A later job that wires the tiles in should add the phone look.
3. Suggestion: the `_colourTolerance` of 24 is a judgement. A later job could move the shader off the fallback and tighten the tolerance.

## Hand-over

- New files only; no edits to other files. Next job (p2, per the milestone) can import `city_tiles.dart` into the board painter.
- `cityPlazaFountainCell` is public because the star and pool test reads it; the painter can reuse it.

## Commit message

```
map3 p1: iso road tile and 3x3 Centre Plaza (new, unwired)

Add city_tiles.dart: paintCityTile draws a slab tile (built: cream
with a tan centre line and an optional stud; unbuilt: tray with a
lavender inset diamond), and paintCityPlaza draws the nine Plaza
tiles back to front with a fountain on the middle tile. Nothing
imports it yet. Pixel tests on a 960x540 render check the built,
unbuilt, stud, Plaza and fountain colours.
```

## Status row

map3 p1: city_tiles.dart done (paintCityTile, paintCityPlaza, cityPlazaFountainCell) with six pixel tests passing under tools/mine.sh; open: the phone look is untested, paintCityTile has six parameters against the five-parameter rule (question 1), and nothing imports the file yet.

## Delete

- none
