# wave 3 review: flow4b f3 and f4 (read-only)

## Summary
verdict: needs Claude
counts: 2 must, 6 should, 4 could (12 findings)
1. stop_seat_column.dart:200: `_stackPx` takes six parameters; the guidelines allow five (must).
2. city_stop_gate_pick_test.dart:237: the new banner test passes on the old code, so it proves no new behaviour (must).
3. city_stop_panel.dart:134: f4's `tilesLeft` is one less than the engine's `CityNight.tilesLeft`, so a greyed Build can read "Road is finished" while a build is still allowed (should).
Checks: none run (read-only review; `git diff` and reads only).

## Findings
- **must** packages/party_host/lib/src/ui/stop_seat_column.dart:200 `_stackPx` has six parameters (context, lines, style, widthPx, gapPx, maxLines) against the five-parameter limit → bundle `gapPx` and `maxLines` into a small value object.
- **must** packages/party_host/test/city/city_stop_gate_pick_test.dart:237 the new "banner is cut to one why row" test only checks `maxWhyLines == 1`, which the existing 900 px switch (city_stop_panel.dart:103) already set before this wave, so it passes on the old code → assert the headline's `maxLines == 1` in the mounted banner so it fails without the change.
- **should** packages/party_host/test/city/city_stop_gate_pick_test.dart:42 the brief's "null above 900 px" half is not tested, and the test copies the panel's 900 (city_stop_panel.dart:27) rather than reading it → test the null branch through the panel, or remove the switch as dead and say so.
- **should** packages/party_host/test/city/stop_view_test.dart:150 the choosing, reveal and crew-reveal tests (also lines 167, 313) now use 4 seats, so no test checks full-text rows for 5 to 8 seats → keep one 8-seat full-text case at one frame, or state that the full text is no longer checked above 4 seats.
- **should** packages/party_host/lib/src/ui/city_stop_view.dart:51 the class doc says the map keeps "at least a third of the body", but `_minMapShare` is 0.35 (line 30) → write "35%".
- **should** packages/party_host/lib/src/text/shop_text.dart:68 the five public compact constants (`compactReady` to `compactByDefault`) have only a `//` comment, no dartdoc → make each a `///` line saying what it is for (a compact seat word, no cost).
- **should** packages/party_host/lib/src/ui/stop_seat_column.dart:8 imports city_stop_view.dart, which imports this file back (city_stop_view.dart:10), for `StopSeat` (defined at city_stop_view.dart:33) → move `StopSeat` into its own file so the cycle goes.
- **should** packages/party_host/lib/src/ui/city_stop_panel.dart:134 `tilesLeft` is `roadLength - 1 - tilesBuilt`, one less than `CityNight.tilesLeft` (city_night.dart:92), which gates Build (city_night.dart:130 and 143); with one tile left and Bolts short the phone says "Road is finished" → pass `night.tilesLeft(id)`, unless Claude confirms the Plaza rule the brief's `-1` assumes.
- **could** packages/party_host/lib/src/text/shop_text.dart:77 the doc reads `row:"Ann: Build 2 = 6 Bolts"` with no space after the colon (typo from this wave) → add the space.
- **could** packages/party_host/lib/src/ui/stop_seat_column.dart:75 the timer is measured with `maxLines: 1` and an ellipsis, but the drawn `Text` at line 81 has no `maxLines`, so a wrapped timer would be taller than measured → give the `Text` the same `maxLines: 1` or measure it without one.
- **could** packages/party_host/lib/src/ui/stop_seat_column.dart:61 the plan is built twice per build (from city_stop_view.dart:175 and again in `_seatList` at line 140), each with up to 12 text layouts → pass the plan down once, or accept the cost and say so.
- **could** packages/party_host/test/city/city_stop_gate_pick_test.dart:240 the banner test runs at `HostLook.menu` only, against review-rules A6 ("every look") → wrap it in `forEachLook`.

## Decisions to confirm
- stop_seat_column.dart:19 compact rows use up to three columns, where the brief said two when shorter; needed for 7 to 8 seats on the phone host (f3 Decisions). Needs a real-font check.
- Tests for f3 and f4 went into existing test files (stop_view_test, gate_banner_test, local_shop_panel_test, city_stop_gate_pick_test); coding-guidelines §9 says new tests go in a new file. The briefs' allow lists named these files, so the brief and the guideline disagree (Claude to decide).
- city_stop_panel.dart:134 uses `roadLength - 1 - tilesBuilt` as the brief says; see the should finding above (f4 question 1).
- stop_view_test.dart:53 `_longSeats` went from 12 to 30 so the scroll fallback still scrolls once rows fit at 12; the fixture changed, not the assertion.
- The 900 px switch (city_stop_panel.dart:103) is effectively unreachable (f3 question 1); remove or keep is Claude's call.

## Could not check
- No tests, analyze or tools/review.sh run (read-only job). The computed values in both reports (row 7 bottom 470 vs 456, scroll extent 0, banner about 80 px, the 596 frame px left column) are not verified.
- f4's "Road is finished" test with `tilesLeft: 0` fails on the old code by reading (old code shows "Need 3 Bolts"); the `tilesLeft: 3` test does not compile on the old code, so its old-code result is unknown.
- run-findings.md entries name city_stop_mount_screen_test.dart, which neither commit touches; not counted against this wave.
- Review-rules A1 to A6 self-check lines were read against the diff only; the phone "Show on this device" and joined-phone "not touched" claims were not traced past the changed files.
- Real-font rendering of the compact rows and the banner on a device: not checkable here.

## Commit message — a draft
review: flow4b wave 3 (f3, f4) findings, 2 must and 6 should

Read-only review of f3 (seat rows, compact banner) and f4 (Road is finished
reason) against the guidelines, the review rules and their briefs. Writes only
the report. Findings: StopSeatColumn._stackPx has six parameters; the new
banner test passes on the old code; the tilesLeft formula is one less than the
engine's; the StopSeat import cycle and a few docs and tests need fixing.
The fixes go to a worker job, not this review.

## Status row
flow4b wave 3 review (f3, f4): done, 2 must, 6 should, 4 could; open: fix the two musts, decide the tilesLeft -1 and the dead 900 px branch, confirm the 3-column compact rows and the test-file placement.

## Delete
- none
