# j6 report: gate banner gone at the reveal, non-winners told

## Summary
- `shop_text.dart`: `gatePutOn`, `gateOpened`, `noGate`, reusable `gateRevealLine(picker:, target:, isOpened:)`.
- `city_stop_panel.dart`: banner passed only while `stop.reveal == null`; `_gateLines` from `gateWinner`, `gateTarget`, `StopReveal.openedGate`; none for a winner at the host screen.
- `city_stop_view.dart`: `gateLines` parameter to the seat column.
- `stop_seat_column.dart`: `gateLines` block (key `stopGateReveal`) inside the scrolling seat list, above the rows, one ellipsized row each. Not counted in `heightPx` or the layout choice, so the map never gives up height (the draft's open question 1 is fixed in every layout: beside, stacked under the map, with the shop panel).
- New tests: `stop_gate_reveal_test.dart` (panel level; 4 devices incl. 640x360, every look) and `stop_view_gate_test.dart` (view level; 4 and 8 seats, with and without shop panel, 4 frames, every look). Existing test files unchanged (so none grew past 500 lines).
- `tools/mine.sh`: OK 129 tests, analyze clean.
- Lib parts follow the draft patch (applied by hand, `git apply` not permitted); the seat-column change differs as above.

## Decisions
- Gate lines scroll with the rows: when rows already fill the column, the lines push the last rows below the fold (scrollable). Chosen over shrinking the map, as the brief asks.
- A winner at the host screen (host phone or keyboard) gets no lines (their view is unchanged).
- Map-size test at the panel level compares a remote winner (lines) with a host-phone winner (none).

## Computed values
- Opened case lines: `["Mia put a gate on Kim's road", "Kim opened the gate"]`; the rival is funded to `tileCost` Bolts so the Build pays the gate.
- Map size equal with and without lines at every frame/look/seat count/panel combination tested (4 frames x 4/8 seats x panel on/off x all looks).
- Long name `Bartholomew-Maximilian-Wolfeschlegelsteinhausen`: maxLines 1, `didExceedMaxLines` true at 640x360 phone host and TV, no overflow.
- No pinned height moved.

## Self-check
1. Host setups: host-phone winner and remote winner, panel tests (stop_gate_reveal_test); TV/PC host and joined phone: remote phones unchanged, no code touched. Older peer: no wire change.
2. State: lines exist only while `reveal != null` and a gate winner exists; nothing added to the controller.
3. Pause/away/"Get ready"/dropped link/results: unchanged paths; the lines derive from the reveal only.
4. Stayed in allow.
5. No stop needed.
6. Every look via `forEachLook`; no fixed pixel heights added.

## Notes
- Mutation proof not run separately: the new parameter and strings do not exist on the old code, so the tests would not compile there.
- Question: with 8 seats on a short stacked column the lines may hide rows below the fold until scrolled; say if that needs a tweak.

## Commit message
remoteshop1a j6: gate banner gone at the reveal, seat list tells what

The gate banner stays for the pick and the build and is dropped at the
reveal. Non-winners see one to two lines in the seat list: who put a gate
on whose road, that the rival opened it, or "No gate this time". The lines
scroll with the rows, so the map keeps its size in every layout. The text
builder ShopText.gateRevealLine is reusable. Host screen winners and remote
phones are unchanged.

## Status row
j6 done: banner gone at the reveal, gate lines in the seat list (TV and phone host), map size unchanged in all layouts; open: lines can push rows below the fold on a short list.

## Delete
- none
