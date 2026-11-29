# map3fix f6 report: district lamps clear of the name pills

## Summary

STATUS: stopped. The job depends on f3, which is not in this worktree. No code was changed.

- `cityNamePillRects` does not exist. The brief says f3 added it to `city_marks.dart`, but the file here has no such function. `git log` shows f2 (`8cf24b86`) as the latest map3fix commit; there is no f3 commit. `paintCityNames` also still uses the old Plaza font size (`_plazaUnits = 24`), not the f3 value.
- The test (step 2) needs the pill rects, and the brief says to take them from `cityNamePillRects`. Without it, the test would have to re-derive the pill sizes from TextPainter metrics, which duplicates f3's source of truth. I did not write that.
- No lib or test file was edited. `tools/mine.sh` was not run, because there was nothing to check.

### Geometry worked out by hand (design units, 1920 x 1080 stage)

These use the constants in `city_grid.dart`: `project` gives `x = 960 + (gx - gy) * 60`, `y = 130 + (gx + gy) * 30 - h * 120`. TV 960x540@2.0 and tablet 960x600@1.333 both fit at unit 0.5, so the design-unit geometry is the same on both. The font stays at 26 units on both, because `minNamePx / (unit * pixelRatio)` is 18 at most, below 26. The phone frame has no district pills.

| District | Outer corner (gx, gy) | Base | Top at h=0.9 | Pill centre | Result at 0.9 |
|---|---|---|---|---|---|
| Cog Hill | (0, 0) | (960, 130) | (960, 22) | (960, 66) | Pole runs through the pill (pill y about 41 to 91). |
| Candy Harbour | (13, 0) | (1740, 520) | (1740, 412) | (1665, 410) | Disc is inside the pill (pill x about 1565 to 1765). |
| Lantern Ridge | (0, 13) | (180, 520) | (180, 412) | (255, 410) | Disc is inside the pill (pill x about 155 to 355). |
| Pepper Park | (13, 13) | (960, 910) | (960, 802) | (1235, 880) | x 960 is outside the pill's x range (about 1145 to 1325). Probably clear. |

The pill extents are estimates, not measured: height is about 50 units (about 32 for text plus 18.2 padding), and half widths are about 70 to 100 units. The f3 test would measure them.

Clearance by height, from the same estimates:
- Candy Harbour and Lantern Ridge: the disc top must be below the pill bottom (y about 435), so the pole top is at y at least 449, which gives h at most about 0.59. A 0.5 pole clears them with margin.
- Cog Hill: the pole runs from y 130 up to the top, so it crosses the pill whenever the top is above y 91 (h above 0.32). The disc must also clear the pill, which needs h at most about 0.21. A shared height short enough for Cog Hill (about 0.2) leaves the other lamps as stubs.
- So shortening `_lampHeightTiles` alone cannot clear Cog Hill without making the lamps stubs. The brief's fallback is to move only Cog Hill's pill centre (`_districts`), but the Cog Hill pill is already near the top of the stage (y 66), so there is little room above it.

## Checks

- None run. The job stopped before any change. `tools/mine.sh` will be run once f3 is in place and the job resumes.

## Questions

1. Is f3 meant to be merged before f6 runs? If so, f6 should be re-run after it lands. The rect function and the Plaza change are both f3's.
2. Cog Hill: shorten all lamps to about 0.2 tile (stubs), or move the Cog Hill pill centre up or sideways (the brief's fallback)? Moving it needs a stage-margin decision.
3. Or let lamp height differ per district (a value in `_districts` or a per-corner height)? That changes the one-height design, so it needs a decision.

## Hand-over

- Blocked: f3 (`cityNamePillRects`, the Plaza font and the `_plazaUnits` change) is not in this worktree.
- Nothing in the working tree was changed by this job.

## Commit message — a draft

None. The job stopped with no change to commit.

## Status row

map3fix f6 (district lamps clear of name pills): stopped. Not done: lamp height, test and pill move. Blocked on f3 (`cityNamePillRects` not in tree); Cog Hill needs a design decision (stub lamps or pill move).

## Delete

- none
