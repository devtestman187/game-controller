## Summary

STATUS: stopped, design decision needed. The strict test the brief asks for fails on the current art, and a minimal move of the pill cannot fix it.

- city_gate_test.dart: `_tokenHeads` is now every road and lane tile's head (48 heads, as the painter draws them at tile centres, raise 27, radius 30). The test also checks the tail triangle against every head except the gate's own tile (no token stands on the gate tile, and the tail tip ends there).
- city_render_test.dart: new shot `gate-centre-<frame>.png`: gate on cog-hill tile 3 = (4,4), tokens on cog-hill tile 1 = (3,3) and cog-hill-lane tile 0 = (4,2), built = token + 1 (last-built-tile rule). Frames TV 960x540@2.0, tablet 960x600@1.333, phone host 1200x540@0.667. It decodes, not blank; I didn't look at the PNGs.
- city_gate.dart: unchanged.

## Measured (tools/mine.sh, test "the gate pill and tail clear every token head...")

Fails on the current code at 115 units. Samples from TV 960x540@2.0:
- Pill covers a head: cog-hill tiles 2 and 3, lantern-ridge tiles 1 and 3 (3 heads at cog-hill tile 3).
- Tail covers a head: cog-hill 2 and 3, candy-harbour 1, 3 and 4, pepper-park 2 and 3, lantern-ridge 3.
- Gate (4,4) with heads (3,3) and (4,2): TV the pill and tail both cover (3,3) (the tail runs straight up the centre line through (3,3)'s head). I did not compute (4,2) separately. I did not finish the per-frame counts for tablet and phone: the failure list shows more entries than the TV one, but I did not count them.
- Deviation from 115: none made.

## Why I stopped

The gate tile (4,4) sits in the middle of the road grid: heads at (3,3) (0,-87), (4,3) and (3,4) (±60,-57), (4,5) and (5,4) (±60,+3), (5,5) (0,+33), all radius 30. Gaps between neighbouring heads are about 7 units. A straight tail from the tile centre to a pill straight above or below cannot clear them. Only a slanted tail from a pill pushed sideways (about 40 units at 115 lift on my rough hand calculation) might, and the pill itself also fails on several tiles. That changes the tail shape and the side rule in spec line 49, which is a design decision, not a minimal lift move. Also "any head on any road or lane" is stricter than the game (tokens only stand on the last built tile of their road, one per player). Options: (a) test only heads that can really occur (last-built tile of each road, token one tile before the gate); (b) allow a slanted tail and sideways push on centre-line tiles; (c) exempt the tail where it ends in the gate's own tile column. I recommend (a) plus the tail test on those heads.

The test is left strict and fails; I did not loosen it.

## Self-check

1. Hosts: frames TV, tablet, phone host in the gate test and the centre shot; joined phone and older peer are not touched by this art.
2. Kept state: none.
3. Pause, away, results: not touched (painted marker only).
4. Stayed inside allow:.
5. Stopped on the design decision above; file city_gate.dart, because the fix changes the tail and side rule.
6. Looks: the art is look-independent geometry; no fixed pixel height added.

## Hand-over

Questions: 1 Choose option (a), (b) or (c). 2 Should the tail test exclude only the gate's own tile?

## Commit message

f5 test: gate pill and tail against every road and lane head (failing)

Test now checks every road and lane token head against the pill and the
tail on all frames, and the render test adds a centre-line gate shot.
It fails on the current art: pill and tail cross heads on centre-line
and neighbouring tiles. city_gate.dart is unchanged; needs a design call.

## Status row

map3fix f5: strict head test and gate-centre shots added; it fails (pill and tail cross heads on the centre line), open: design decision on tail/side rule.

## Delete

- none
