# flow4b s4 report — gate banner in the left column; seat rows

STATUS: partly done. Banner part done; the "8 seats / 4th seat never cut off" must-have is NOT met in all frames and needs a layout decision.

## Files changed
- `city_stop_view.dart`: new optional `banner`, stood in the LEFT column above the map in the layout (no overlay); seat rows measure with TextPainter and go to two columns only when one column does not fit and two are shorter.
- `city_stop_panel.dart`: the panel hands the banner to `CityStopView.banner` (the Positioned overlay and Stack are gone); a LayoutBuilder passes `maxWhyLines: 1` when the left column is under 900 frame px (`_wideLeftColumnPx`), else null.
- `gate_banner.dart`: `maxWhyLines` (ellipsis), headline `maxLines` 2 (`maxHeadlineLines`).
- `stop_view_test.dart`: new tests: banner right edge <= map right edge, banner above map, never overlaps map / stopTimer / local panel at the 3 frames, with and without panel; seat rows inside the seat column (cases that fit today only, see below). Each runs in every look.

## Checks
- `tools/mine.sh`: OK (28 tests, format, analyze). The other allowed test files (gate_pick, gate_banner, dot, banner_render, thumby, phone_host, mount) also pass (37 tests in all).

## Open (must-have 2 not fully met) — a design decision
Measured in the test font (Ahem, wider than the real font, so pessimistic), with the real stop layout:
- Phone host 1200x540@0.667 with the local panel and a banner: the left column is only 596 frame px wide and body is 392 px high; the banner takes 127 px (64..191), map 150, timer 40, which leaves a seat area of 51 px (4 seats need ~140). Tablet with panel: seat area 76 px. TV with panel and 4 seats: 51 px.
- 8 seats, no panel, TV and tablet: the seat column is fixed 360 px wide; one column overflows its height (row 7 bottom 540 vs 516 at tablet, 470 vs 456 at TV) and two columns of 176 px wrap every row to 3 lines, so they are no shorter.
- Without a banner or panel, 4 seats fit at all three frames (case list in `_fittingSeatCases`).
Fixing it needs a vertical re-split (map share vs seats by measured need), a wider seat column for many seats, or a smaller banner (headline is 2 rows tall at 127 px). That is the "layout redesign beyond the brief", so I stopped. The scroll stays as the fallback, so no row is lost, just reachable by scrolling.

## Questions
1. Allow the map to shrink to a minimum so seats get their measured height first (and the seat column a variable width for 5-8 seats)?
2. Is a 2-row headline acceptable on the phone host, or should the dot+headline be one row (cut the banner to ~80 px)?
3. Real fonts are not loaded in tests; the 8-seat case may fit with the real font. Can a golden/real-font check be run on a device by the owner?

## Computed values
Phone panel+banner: body 64..456, banner 64..191, map 199..348.4, timer 356.4..396.4, seat list 404.4..456, row height 62 (two lines at 294 px wide). Tablet panel+banner: list 440.4..516, rows 62 high. TV 8 seats no panel: rows 31 or 62 high, row 7 bottom 540/470.

## Commit message
flow4b s4: gate banner in the left column, seat rows measured

CityStopView takes a banner stood above the map in the left column, so it
never reaches the right column, the countdown or the map. GateBanner gets
maxWhyLines (1 under 900 px) and a 2-row headline cap. Seat rows go to two
columns when that is shorter. 8 seats and panel+banner on short frames still
need a layout decision (see s4-report).

## Status row
s4: banner in the left column (no overlay, no overlap with map/timer/panel at TV/tablet/phone) done; 8 seats / panel+banner seat rows still cut at short frames: open, needs layout decision.

## Delete
- none
