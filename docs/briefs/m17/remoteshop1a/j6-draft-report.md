# j6 report: gate banner gone at the reveal, non-winners told

## Files changed
- `shop_text.dart`: `gatePutOn`, `gateOpened`, `noGate`, and the static `gateRevealLine(picker:, target:, isOpened:)` (returns the lines; `target` null gives `noGate`).
- `city_stop_panel.dart`: the banner is passed only while `stop.reveal == null` (pick and build keep it, `gatePlaced` headline included). New `_gateLines` uses `controller.gateWinner`, `gateTarget`, `StopReveal.openedGate` and `nameOf`; no new state. It returns nothing when the winner sits at the host screen (`_isOnHostScreen`), so the winner's own view is unchanged.
- `city_stop_view.dart`: new `gateLines` parameter, handed to the seat column.
- `stop_seat_column.dart`: new `gateLines` block (key `stopGateReveal`) above the rows, one row each, ellipsized. `_plan` adds its height (measured at one row per line), so the list does not overflow.
- Tests: `city_stop_gate_pick_test.dart` (panel-level: remote winner via a new `remotePicker` mount flag, opened, not opened, no pick, no pick round, host-phone winner, map size, long name), `stop_view_test.dart` (builder, 4 and 8 seats with and without a shop panel, map size, long name). `gate_banner_dot_test.dart` not changed: the banner phases are covered in the gate pick test.

## Tests
Banner present during the pick and the build, absent at the reveal (all 4 frames incl. 640x360 phone host, both looks). Reveal map is the same size with a gate placed and with none (host-phone winner, all 4 frames). Names ellipsize at 640x360 and TV 960x540. `tools/mine.sh`: OK 130 tests.
Computed values: opened case lines are `["Mia put a gate on Kim's road", "Kim opened the gate"]`; the rival is funded to `tileCost` Bolts so the Build pays the gate.

## Notes and questions
1. The map keeps its size only where the seat list stands beside it (no shop panel). Where the list stands under the map (shop panel, or a body under 640 px) the map gives up one or two lines of height to the gate lines. The banner no longer takes height there at the reveal, so the map is no smaller than before this job. The test for equal sizes at the view is on the beside layout only; the panel-level test compares host-phone winner stops, which have no lines. Say if the stacked layout must keep the map size exactly.
2. No pinned height moved.
3. "Winner's own view unchanged" is read as: a winner who sits at the host screen (host phone or keyboard player) gets no gate lines. On a TV the seat list is the same for everyone else.
4. Mutation proof (tests fail on the old code) was not run separately: the new parameter and strings do not exist on the old code, so the tests would not compile.

## Commit message
remoteshop1a j6: gate banner gone at the reveal, seat list tells what happened

The gate banner stays for the pick and the build and is dropped at the
reveal. Non-winners see one to two lines in the seat list: who put a gate
on whose road, that the rival opened it, or "No gate this time". The text
builder ShopText.gateRevealLine is reusable. Host screen winners and remote
phones are unchanged.

## Status row
j6 done: banner gone at the reveal, gate lines in the seat list (TV and phone host); open: stacked layouts give the map's height to the lines (question 1).

## Delete
- none
