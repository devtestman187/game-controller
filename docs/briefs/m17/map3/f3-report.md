## Summary

- The vertical clamp in `_markerRect` can never fire. I removed the vertical shift from `_markerRect` in `city_gate.dart`, which left only the horizontal clamp. I ran the existing stage-containment test against `_markerRect` with the vertical shift neutralised (`0 * shiftY`) over all 8 roads, tiles 0-4, open and closed, on the TV, tablet and phone-host frames. It passed with 7 of 7 tests, so no pill leaves the stage vertically, its sticker shadow included. No tile can make a clamp-dependent test fail, so none was written.
- I kept `the gate marker pill and its sticker shadow stay inside the stage on every road tile and frame` (city_gate_test.dart). It still checks top, bottom plus shadow, left and right.
- `city_painter_test.dart`: added a positive case (a room centred on `stage.centreOf((gx: 6, gy: 6))` touches the Plaza diamond) and a negative case (the same room shifted 4 tile widths down does not), at each of the three sizes.
- Computed values: none beyond the pass/fail result above. The expectations are boolean.
- `tools/mine.sh`: OK, 77 tests in party_host.

## Self-check (review-rules part A)

- A1: Host setups: the stage test covers the TV and tablet frames (phone: false) and the phone-host frame (phone: true). A phone on "Show on this device", a joined phone and an older peer don't apply to this drawing code.
- A2: Kept state: none. These are pure drawing functions. The stage test shows it by evaluating each frame afresh.
- A3: Pause menu, host away, player away, "Get ready", dropped link, results, leaving: none apply, because only a rect is computed.
- A4: I stayed in the allowed files: `city_gate.dart`, `city_gate_test.dart`, `city_painter_test.dart` and this report.
- A5: Nothing needed overstepping. I did not touch `city_marks.dart`, `city_layout.dart` or `city_overlay_painter.dart`.
- A6: Looks: the pill is sized in stage units with no fixed pixel height. The test `…stay inside the stage on every road tile and frame` covers all three frames. The HUD tests run at `_tvSize`, `_phonePortrait` and `_phoneLandscape`.

## Commit message

map3 f3: drop the dead gate vertical clamp, test HUD overlap

The vertical clamp in the gate pill rect never fires on any road tile
or frame (checked by running the containment test without it), so it
is removed and the horizontal clamp stays. The Plaza HUD-overlap
helper now has a positive and a negative case.

## Status row

map3 f3: the dead vertical gate clamp is removed and `_diamondTouches` has a positive and a negative case; nothing open.

## Delete

- none
