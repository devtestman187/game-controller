# map3fix3 plaza1 report

## Files changed
- packages/party_host/lib/src/city/art/city_marks.dart: new public `cityPlazaPillRect` (= `cityNamePillRects(...).first`, so the painted rect and the tested rect share code); phone host uses a new `_plazaPhoneCenter`; text 'Center Plaza'; comments in US spelling.
- packages/party_host/test/city/art/city_marks_test.dart: phone pill expectations moved to the new center; new cases for clashes on phone, TV and tablet, and for `cityPlazaPillRect`.
- docs/briefs/m17/map3fix3/plaza1-report.md: this report.

## Phone pill center (stage units, for the spec)
- Old: (960, 426). New: (580, 890).
- Why there: every road tile 0-5 of all 8 roads has a head (tile center minus 27 units) and ring (37.2) that together block a continuous band from y 179 to 767 across x 719-1201 (the pill is about 482 x 61 units in the test font at 36 units). No spot near the fountain is clear. The new spot is backdrop to the left of the board's bottom corner: bottom edge y 920.6 (strip starts at 930), right edge x about 821 (board edge at the pill's top row is x 837), far from the fountain star and from every token.
- Not run against a real font: with a narrower real font the pill is narrower, so it is only clearer.

## Computed test values
- head raise 30 * 0.9 = 27 units; ring reach 30 * 1.24 = 37.2 units (screen: times stage.unit). Clash = distance from head center to pill rect < ring reach.
- Phone 1200x540@0.667: no clash on any of the 48 road cells.
- TV 960x540@2.0 clashes (7): cog-hill 4, cog-hill 5, cog-hill-lane 3, 4, 5, lantern-ridge-lane 4, 5.
- Tablet 960x600@1.333 clashes (9): the TV's 7 plus candy-harbour 5 and lantern-ridge 5.
- TV and tablet were not moved (as the brief says). Their tests pin the measured clash lists, so they fail if the pill or tokens move.
- First run of the new phone test against the old position: not run on the old base (the position change and the test went in together); the TV/tablet cases failed first with empty lists, which showed the lists above.

## Checks
- tools/mine.sh: format and analyze pass; ONE test fails, outside my allow list: packages/party_host/test/city/art/city_overlay_painter_test.dart, "the Centre Plaza pill on the phone host frame a token standing under the pill is painted over it". It puts a token under the old phone pill position, which moved. It needs a new probe at (580, 890) or a rewrite.

## Questions
1. city_overlay_painter_test.dart (lines 29, 101, 342, 360, and the failing test) needs the follow-up above; also 'Centre Plaza' remains in comments of city_gate.dart, city_grid.dart, city_layout.dart, city_overlay_painter.dart, city_painter.dart, city_tiles.dart and in city_overlay_painter_test.dart and city_render_test.dart (outside allow).
2. The TV and tablet pills cover heads of Plaza-end tokens by design; the clash lists above need an owner decision.
3. The phone pill now floats away from the fountain; confirm that is acceptable for "Center Plaza".

## Commit message
map3fix3 plaza1: phone Center Plaza pill clear of tokens

New cityPlazaPillRect shares the rectangle paintCityNames draws.
The phone pill moves from (960, 426) to (580, 890) stage units, on free
ground beside the board's bottom corner, so no token head or ring of any
road tile reaches it. TV and tablet keep their place; tests pin their
measured clashes. The name reads 'Center Plaza'.

## Status row
plaza1: phone Plaza pill moved clear of all 48 road-tile tokens, 'Center Plaza' text in city_marks; open: city_overlay_painter_test.dart phone pill probe, remaining 'Centre' comments, TV/tablet pill clashes (7 and 9 tiles).

## Delete
- none
