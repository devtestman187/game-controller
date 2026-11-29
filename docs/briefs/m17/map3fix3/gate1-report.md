# map3fix3 gate1 report

## Files
- city_gate_anchors.dart (new): `cityGateAnchor(roadId, tileIndex, {phone})`, const table 8 roads x tiles 0-4 x (standard, phone), every entry the placeholder (0,-90) / (0,-110); throws ArgumentError / RangeError.
- city_gate.dart: 355 -> 153 lines. `cityGatePillSize` (new), `cityGateMarkerRect` = tile center + anchor * unit. Tail, 115 lift, _isBelow, upper-half rule, outward push, x clamp and the stale "75" comment are gone. Pill: rounded rect, fill #FFD9DE closed / green #D5F5E3 open, red dot #FF4D5E (green dot + tick open), text in ToyType.frame.body bold, 12 px font floor.
- city_gate_art.dart (new, `part of` city_gate.dart, 231 lines): planks, hanging plank (woodDark, drops 40% of a plank's length), pole at +44,+6 units, 56 high, with a red triangle and paper "!"; open pennant on the same base. New public `cityGateSignPoints` (triangle and pole corners) so the clearance test checks what is drawn.
- city_gate_test.dart: rewritten for the new behavior.
- Other listed tests needed no change; city_gate_head_test.dart (not listed) and all of test/city/art pass.

## Test values
I did not print computed values. Expectations are derived in the tests: rect center == tile center + anchor * unit; width == height * 1.65 + text width ("Bridge closed"/"Bridge open"; spacing 0.4+0.4+0.6+0.25 of height); sign points > 37 * unit from the head center (tile center - 27 * unit) on tile 0 of every road and frame.

## Questions / suggestions
1. Tests dropped because they pinned the old pill: previous-tile token clearance, Plaza-name overlap, below-tile cover list, outward half-width. Own-tile head clearance and stage containment stay. anchors1 should bring back previous-tile, Plaza-name and roof checks with the real table.
2. The placeholder passes stage containment on every frame; the real table must too.

## Commit message
map3fix3 gate1: on-tile bridge art and tail-free anchored pill

The gate marker is now a sticker pill at a fixed anchor from a table
(placeholder values until anchors1), with no tail or lift code.
The closed bridge gains a hanging plank and a red triangle "!" sign
on a pole offset clear of a tile-0 token. Gate art moved to a part file.

## Status row
gate1 done: on-tile art, tail-free pill, anchor table API; open: anchors1 must replace the placeholder anchors and restore previous-tile/Plaza/roof tests.

## Delete
- none
