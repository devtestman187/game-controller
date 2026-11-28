## Summary

CityStopView (new, `packages/party_host/lib/src/ui/city_stop_view.dart`, ~165 lines): map (key `stopMap`) takes the room, the seat column (360 frame px) stands on its right; a body under 640 frame px puts the column under the map (flex 3:2). The column is the timer (key `stopTimer`, "N s left", or "Time is up" once `reveal` is given) over one row per seat (key `stopSeat-<id>`, "Name: locked in|choosing..." or the choice). StopSeat is in the same file. Text sizes are `max(ToyType.frame size, 12 / scale)` with scale from `HostFrameInfo.maybeOf(context)?.scale ?? 1`. The seat list is a SingleChildScrollView (all rows built, scrolls when it must). No FittedBox.

Tests: `packages/party_host/test/city/stop_view_test.dart`, 5 tests, `tools/mine.sh` OK (5 passed). Run first: one failed on a lazy ListView (fixed to SingleChildScrollView).

Computed values: tile cost 3 (CityRules.standard) so 2 Builds = "Build 2 = 6 Bolts"; frames 1200x540 @0.667 (extraW 240), 960x600 @1.333, 960x540 @2.0; 22 px body x 0.667 = 14.7 dp (>= 12).

## Decisions
- No new ShopText string: `ShopText.row`, `counted`, `save`, `openGate`, `byDefault`, `nothing` cover every row, so shop_text.dart is unchanged.
- A seat with no entry in `reveal` reads "Nothing".
- Reveal Build cost comes from `snapshot.rules.tileCost`.
- StopSeat sits in city_stop_view.dart (file is far under 380 lines), so city_stop_seats.dart was not created.

## Self-check
1. Hosts: frames for phone/tablet/TV scales in every look - tests 1-3. Joined phone and older peer: n/a (a view only).
2. Kept state: none; the view is stateless.
3. Pause menu, host away, dropped link, leaving: not in this job (job w2m mounts it); the reveal phase and Time is up - test 2.
4. Only allowed files touched.
5. No stop needed.
6. Every look (menu and TV): forEachLook in every test; no fixed pixel height for a look-sized widget (the map and column take the room).

## Open
- The narrow-body test checks only that the seats go under the map and nothing overflows. Scrolling of a long list is not asserted (8 seats fit in every named frame).
- Width test: the view stays inside `hostFrameBody` at extraW 240; it does not mount the real Thumby side column.

## Hand-over
Job w2m can mount `CityStopView(snapshot:, secondsLeft:, seats:, reveal:)` in `HostFrameScreen.body`.

## Commit message

stop3a: CityStopView, the TV stop screen body

Map, timer and a seat column (locked in or choosing), then every
choice revealed with the by-default suffix. The seat column goes under
the map in a narrow body, text keeps a 12 dp floor via the frame scale.
Tests run in both looks at the phone, tablet and TV frames.

## Status row

w2c done: CityStopView and StopSeat with tests (5 pass); open: mounting (w2m), scroll test for a long seat list.

## Delete

- none
