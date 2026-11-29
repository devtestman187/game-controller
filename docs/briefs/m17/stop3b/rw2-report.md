## Summary

- city_stop_view.dart: `_SeatColumn` shows a banner column (key `stopRoadCrewBanner`, one `ShopText.roadCrewBanner(name)` line per roadCrew reveal, names taken from the seats list) at the top of the scrolling seat area, and `_status` reads `ShopText.roadworks` for `StopReveal(roadCrew: true)` before the builds case (by-default suffix unchanged). The file is 225 lines, so no split.
- stop_view_test.dart: 5 new tests (every look, three frames 1200x540 @0.667, 960x600 @1.333, 960x540 @2.0): one crew, by-default crew, two crew (one line per name), no banner without crew or reveal, banner and seat inside body and clear of the side column, text at least 12 dp (also at 0.4).
- tools/mine.sh: OK, 30 tests in party_host.
- Computed values: none beyond the expected strings (`Road crew! Name1 built a tile`, `Name1: Roadworks`).

## Decisions

- Banner stands at the top of the scrolling area, under the timer, not as a fixed column child: a fixed child overflowed the seat column by 2.4 px in the narrow share (found by the first run).
- New tests were added to stop_view_test.dart (the brief names it; no new test file is in allow:).
- tests-first was run: the first run failed at compile time (missing `byDefault` arg in my helper), then on the overflow, before the fix.

## Self-check

1. Hosts: TV and phone-hosted frames via the three frames; local panel case in the inside-body test.
2. Banner exists only while a reveal with roadCrew is shown (no-banner test).
3. Pause, away, dropped link: no stop logic touched.
4. Only allow: files changed.
5. No stop needed.
6. Every look via forEachLook; no fixed heights.

## Commit message

Stop view: Road crew banner and Roadworks reveal row

CityStopView shows "Road crew! X built a tile" once the reveal has a
roadCrew entry, one line per name, inside the scrolling seat area.
The row of a roadCrew reveal reads Roadworks. Tests in every look at
the three frames.

## Status row

stop3b rw2: TV road crew banner and Roadworks reveal row done; open: device check.

## Delete

- none
