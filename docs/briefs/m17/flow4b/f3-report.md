## Summary
All seat rows (4 to 8) now lie inside the seat column with no scrolling at TV 960x540@2.0, tablet 960x600@1.333 and phone host 1200x540@0.667, with and without the local panel, with a banner, in every look. The gate banner is one headline row when `maxWhyLines` is set. `tools/mine.sh`: OK, 94 tests; `tools/review.sh`: 0 fail. tests-first: the new fit test failed on the old code (8 seats: row 7 bottom 470 vs 456).

Files:
- `lib/src/ui/stop_seat_column.dart` (new): `StopSeatColumn`, moved out of the view. It picks the first layout that fits the height: full rows in 1 column, full in 2, compact in 1, 2, then 3 columns; else the shortest (scrolls). Compact row: `Name: Build 2*`, one line, ellipsis, 4 px gap (full rows keep 8). The last row has no trailing gap. Text is measured with the ambient `DefaultTextStyle` merged, like the Text widget.
- `lib/src/ui/city_stop_view.dart`: 323 -> about 190 lines. The seat area under the map takes its measured height first; the map keeps at least 35% of the body height. Beside the panel in a narrow body the old 3:2 flex stays.
- `lib/src/ui/gate_banner.dart`: with `maxWhyLines` set the headline is `maxLines: 1`.
- `lib/src/text/shop_text.dart`: compact words ready, choosing, Save, Gate, `*`, `compactBuild`.
- `test/city/stop_view_test.dart`, `test/gate_banner_test.dart`, `test/city/city_stop_gate_pick_test.dart`: tests (below).

## Tests
- stop_view_test: 4..8 seats x 3 frames x panel yes/no, with banner: every row inside the scroll view rect, `maxScrollExtent == 0`, map height >= 0.35 x body. New compact-text test (8 seats, phone, panel, banner: `Name0: Build 2*`, `Name1: Save`, `Name2: Gate`, `Name0: ready`, `Name1: choosing`).
- gate_banner_test: with `maxWhyLines: 1` the headline has maxLines 1 and the banner is shorter than without (400 px wide, long headline).
- city_stop_gate_pick_test: through the real `CityStopPanel`, at all three frames the banner gets `maxWhyLines == 1` and the left column (map width / scale) is under 900 frame px.
- Existing tests changed (not weakened): the tests that read full row text with 8 seats now use 4 seats (`_fewestSeats`), since 8 seats are compact by design; `_longSeats` 12 -> 30 so the scroll fallback still has something to scroll (12 compact rows fit now).

## Computed values
Phone panel + banner: body 64..456 (392); compact rows measured 31 px high, 4 px gap; 8 seats = 3 columns x 3 rows = 101 px, list 104 px. Old failing value: row 7 bottom 470 vs 456 (phone, 7 seats, no panel); 5 seats panel row 2 bottom 461.2 vs 456; 7 seats 488.2 vs 456 (2 columns). Scroll extent after the fix 0 (it was 1.2 until the trailing row gap was dropped). Frame check: with a 4800x1080 device the left column stays 596 frame px, so the 900 px branch is not reachable on any real frame.

## Self-check (R part A)
1. Hosts: TV, tablet, phone host with/without panel: the 4..8 seat test; phone on "Show on this device"/joined phone/older peer: not touched (no wire change).
2. No kept state added.
3. Reveal/results: compact test and reveal tests; pause, away, drop: not touched.
4. Stayed inside allow.
5. No stop needed.
6. Every look: all tests use `forEachLook`; no fixed pixel height for a look-sized widget (seat height is measured).

## Decisions
- Compact uses up to 3 columns (needed for 7-8 seats on the phone host: 2 columns need 4 rows x 35 = 136 > 104 px). In Ahem (wider than the real font) the 3-column rows are cut with an ellipsis; the real font should show more. Device check by the owner is still advisable.
- The "null above 900 px" case can't be tested through the panel: no frame reaches a left column of 900 px (see above). `_wideLeftColumnPx` in `city_stop_panel.dart` is effectively always 1 now; I did not touch it.

## Questions
1. Is the 900 px switch in `city_stop_panel.dart` dead? Remove it in a later job?
2. 3 compact columns on the phone host with 8 seats cut names in Ahem; accept, or give the seat area more than the 65% the 35% map minimum leaves?

## Commit message
flow4b f3: every seat row visible at 4 to 8 seats, compact banner

StopSeatColumn moves out of CityStopView. Rows go full, then compact (name,
short status, one line, up to 3 columns) when the height is short. The seat
area under the map takes its measured height; the map keeps 35% of the body.
GateBanner shows a one-row headline when maxWhyLines is set (about 80 px).
Tests cover 4 to 8 seats at the TV, tablet and phone-host frames.

## Status row
f3: 4 to 8 seat rows fit without scrolling at TV, tablet, phone host (with panel and banner), compact banner on phone host done; open: real-font device check of the 3-column compact rows.

## Delete
- none
