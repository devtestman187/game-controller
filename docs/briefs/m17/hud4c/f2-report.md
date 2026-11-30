# hud4c f2 report: move CityHudTile out of the dial file, tidy the tile painter, test the dial ring

## Summary

- `CityHudTile` and its painter moved from `city_hud_dial.dart` to a new `city_hud_tile.dart`. `city_hud_dial.dart` now starts with `export 'city_hud_tile.dart';`, so `city_hud.dart` (unchanged) still gets `CityHudTile` through it.
- The tile painter's bare `0.5` is now `_edgeMidShare`. The midpoints of the centre line are computed once, as Offsets, not twice per coordinate.
- `_TilePainter.paint` is split: `_paintFace` (the two side faces and the top face, outlined) and `_paintMarkings` (the built tile's dashed centre line and stud, or the unbuilt tile's dashed inset diamond). `paint` is now about 15 lines. The brief said "face, dashes"; the second method also holds the stud, because the stud must be drawn after the dashes, as before.
- New test file `city_hud_dial_test.dart`: 4 tests at 2 sizes, each run in both looks (menu and TV). 8 tests, all pass.
- No behaviour change: the paint order and every coordinate are as before. `_towards(left, top, 0.5)` is `_towards(left, top, _edgeMidShare)` with the same value.
- Decision: `_minOutlinePx` (1.0) is copied privately into `city_hud_tile.dart`. The shared-constant finding from REVIEW.md is a separate job; this one may not touch the other files that hold the same value.

Checks: `tools/mine.sh` OK (3 files formatted, 1 package analyzed, 1 package tested: 8 tests). `dart analyze` on the three changed files: No issues found.

## Tests

`packages/party_host/test/city/city_hud_dial_test.dart`. Tests-first: exempt. The ring behaviour is already correct on the base, so these tests pass at once, as the brief says.

Geometry, from the dial's code (`_designRadiusUnits` 90, `_ringRadiusUnits` 54, `_ringStrokeUnits` 30): the radius is side/2, the scale is radius/90, so the ring radius is 0.3 × side and the stroke is 1/6 × side.

- 360 px side: centre (180, 180), ring radius 108 px, stroke 60 px. Probe at 0° (3 o'clock) = (288, 180); at 180° (9 o'clock) = (72, 180).
- 240 px side: centre (120, 120), ring radius 72 px, stroke 40 px. Probe at 0° = (192, 120); at 180° = (48, 120).
- Probes are at 15° steps. The half-ring probes are kept 30° clear of 12 and 6 o'clock. Reason: the round caps reach 30 px past each arc end, about 16° of the ring. The first run failed at 105° (inside the cap at 6 o'clock) and the test was changed to keep clear of the caps; the expectation itself did not change.
- Half (0.5): right-half probes −60°..60° (9 probes) green (`CityPalette.good`, 0x2FCB74); left-half probes 120°..240° (9 probes) tray (`CityPalette.tray`, 0x3D3592).
- Zero: probes 0°..345° (24 probes) all tray.
- One: the same 24 probes all green.
- Clamp: −0.5 gives all tray; 1.5 gives all green.

Each test runs through `forEachLook` (menu, then TV). Sizes: 360 and 240 px.

## Self-check (docs/review-rules.md part A)

1. Host setups: the dial is drawn by `CityHud` on the TV and phone frames. This job tests the dial alone at two square sizes, not the hosts. Not covered here.
2. Kept state: the dial keeps none. Nothing to start or end.
3. Combination with the pause menu, away states, "Get ready", dropped link, results, leaving: not applicable to the dial in isolation; left to the HUD tests.
4. Files: only the four files in `allow:`, plus this report.
5. Stopped: nothing stopped.
6. Looks: every test runs in the menu look and the TV look. The dial has no fixed pixel height; its size is the parent's square.

## Files changed

- `packages/party_host/lib/src/ui/city_hud_dial.dart`: removed `CityHudTile`, its painter and its constants (now 110 lines); added `export 'city_hud_tile.dart';`.
- `packages/party_host/lib/src/ui/city_hud_tile.dart` (new, 148 lines): `CityHudTile`, `_TilePainter` with `_paintFace` and `_paintMarkings`, `_edgeMidShare`, a `_Corners` record typedef, a private `_minOutlinePx`.
- `packages/party_host/test/city/city_hud_dial_test.dart` (new, 138 lines): the ring tests described above.
- `docs/briefs/m17/hud4c/f2-report.md` (this file).

Not touched: `city_hud.dart`, any other file.

## Hand-over

- The dial (`city_hud_dial.dart`) and the tile (`city_hud_tile.dart`) each have one public widget now.
- Open for the review: the duplicated `_minOutlinePx` and the other copies (REVIEW.md "should" item, across jobs), and the digits' text style duplicated from `_style` in `city_hud.dart` (REVIEW.md "should" item for `city_hud_dial.dart:56-60`; not in this job's brief, left as it was).

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

```
hud4c: move CityHudTile to its own file, test the dial ring

CityHudTile and its painter move from city_hud_dial.dart to
city_hud_tile.dart, which the dial file re-exports so city_hud.dart
is unchanged. The tile painter's bare 0.5 becomes a named edge
midpoint share, and paint is split into face and markings methods
so each is under 40 lines. No behaviour change.
The new city_hud_dial_test.dart checks the progress ring at two
sizes in both looks: half, zero, one, and clamping outside 0..1.
```

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

hud4c f2 done: CityHudTile moved to city_hud_tile.dart, tile painter tidied (named midpoint share, paint split), dial ring test added (8 tests pass in both looks); open: the duplicated `_minOutlinePx` and the shared-constant and `_styleOf` findings from REVIEW.md.

## Delete

- none
