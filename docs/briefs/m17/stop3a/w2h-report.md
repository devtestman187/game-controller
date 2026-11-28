# w2h report: stop view tests (12 dp floor, scroll)

## Summary

Test-only fix in `packages/party_host/test/city/stop_view_test.dart`. No lib change.

- Added `_tinyFrame` (1200 x 540, scale 0.4). The "every text is at least 12 real dp" case now runs over `[..._frames, _tinyFrame]`.
  Computed at 0.4: body 22 px x 0.4 = 8.8 dp, button 28 px x 0.4 = 11.2 dp. Both are under 12, so the case exercises the floor.
  The existing frames only reach the floor's range in the other direction: 22 x 0.667 = 14.7 dp, 22 x 1.333 = 29.3 dp, 22 x 2.0 = 44 dp, all above 12 even with no floor.
- The floor in `city_stop_view.dart` (`fontSize: math.max(base.fontSize, _minTextDp / scale)`, about line 115) raises the logical size to 12 / 0.4 = 30 px at that scale, so every text reads at least 12 dp. Without the floor the text would render at 8.8 and 11.2 dp and the case fails. I checked this by reading the code; I did not remove the floor, per the brief.
- Split the old narrow case into two, each named for what it checks:
  - "a narrow body puts the timer and seats under the map": the old placement assertion, unchanged.
  - "a seat list longer than the view scrolls until its last row is reachable": 12 seats in a 480 x 540 frame at scale 1.0. It first asserts the last row (`stopSeat-p11`) starts below the list's viewport, then `scrollUntilVisible` with a 40 px step on the list's `Scrollable`, then asserts the last row's bottom is within the viewport and that there is no exception.
- `_buildCount` doc fixed: it is the number of Builds each build-seat makes (seats 0, 3, 6 ...), and with the standard rules each Build costs 3 Bolts, so the reveal reads "Build 2 = 6 Bolts". The old doc said it was the Bolts a Build costs, which was wrong.
- Added `_longSeats = 12` and `_scrollStepPx = 40.0` as named constants with docs.

Test counts: `tools/mine.sh` ran the package's touched tests: OK 38 tests in packages/party_host. `dart analyze` on the file: No issues found.

Decisions:
- Used a separate `_tinyFrame` constant, not a fourth entry in `_frames`, so the other cases keep their existing frames.
- Kept the narrow placement assertion in its own case rather than merging it into the scroll case, so each case checks one rule.

## Hand-over

- Files changed: `packages/party_host/test/city/stop_view_test.dart` (the cases above), `docs/briefs/m17/stop3a/w2h-report.md` (this file).
- Not run: `tools/check.sh` (left to the script, per the brief).
- The new cases pass on the current code. The floor check is by reading, not by running the code without the floor.

### Self-check (docs/review-rules.md part A)

1. Host setups: the stop view is drawn on the TV and the frame sizes in `_frames` (landscape phone, tablet, TV) and in `_tinyFrame`; the choosing and reveal cases run over all of them. Phone "Play on this phone" / "Show on this device" / joined phone / peer build: not covered by this test file (the view takes a snapshot and seats; no host-setup branching here).
2. Kept state: none in this view; `_pump` sets the device pixel ratio and resets it in `addTearDown`.
3. Combinations: pause menu, host away, player away, "Get ready", dropped link, results, leaving: not covered by these cases (the view is drawn with the timer and reveal only).
4. Only `stop_view_test.dart` and this report were changed.
5. Nothing stopped.
6. Looks: every case runs through `forEachLook` (menu and TV looks). The scroll case uses a fixed 540 px frame height for the whole frame, not for a look-sized widget.

## Commit message — a draft

Test stop view floor at 0.4 scale and scroll the seat list

Add a 0.4 scale frame to the 12 dp text floor case: 22 and 28 px drop to
8.8 and 11.2 dp there, so the case fails if the floor is removed.
Split the narrow case into a placement case and a 12-seat scroll case
that drags the seat list until its last row is reachable. Fix the
_buildCount doc (Builds per build-seat, 3 Bolts each).

## Status row

STOP view tests: wave 2 review fixed. The 12 dp floor is exercised at 0.4 scale, and a 12-seat list is shown scrolling to its last row. Open: the floor is checked by reading, not by a run without it.

## Delete

- none
