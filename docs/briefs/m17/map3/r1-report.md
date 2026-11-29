# map3 r1 report

## Files changed
- packages/party_host/test/city/art/city_render_test.dart (new): renders the full CityMapView under the TV look on three frames
  (tv 960x540 @2.0, tablet 960x600 @1.333, phone 1200x540 @0.667) to PNGs, and checks each PNG decodes and is not one flat colour.
- docs/briefs/m17/map3/r1-report.md: this report.

No lib file changed.

## What the test does
- `<frame>-<n>p.png` for 2, 4, 6, 8 players: tokens spread over tiles 1..4, tilesBuilt equal to each token's tile, 3 Bolts each.
- `gate-upper-<frame>.png`: gate on cog-hill tile 2 (4,3; gx+gy=7). `gate-lower-<frame>.png`: pepper-park tile 2 (8,9; 17).
  `gate-edge-<frame>.png`: pepper-park tile 0 (9,10; 19), the outer tile 0 of a corner road near the bottom edge.
  4 players; one token on the gate tile and one on the tile before it (edge shot: tile 0 has no previous tile, so one token).
- Folder: env `MAP3_RENDER_DIR`, default `E:/AI/m17-scoping/map3-renders`; created; when it cannot be made the test renders and checks but writes nothing.
- The view reads the device ratio once while building, so the test sets the ratio after pumping and marks the view dirty.

## Checks
- tools/mine.sh: format, analyze, party_host tests: OK (6 tests). No computed expectation values (only "decodes, width > 0, more than one colour").

## PNG paths (intended; the sandbox did not let me list the folder, so I could not confirm they exist on disk)
Folder E:/AI/m17-scoping/map3-renders (or $MAP3_RENDER_DIR):
- tv-2p.png, tv-4p.png, tv-6p.png, tv-8p.png
- tablet-2p.png, tablet-4p.png, tablet-6p.png, tablet-8p.png
- phone-2p.png, phone-4p.png, phone-6p.png, phone-8p.png
- gate-upper-tv.png, gate-lower-tv.png, gate-edge-tv.png
- gate-upper-tablet.png, gate-lower-tablet.png, gate-edge-tablet.png
- gate-upper-phone.png, gate-lower-phone.png, gate-edge-phone.png

I looked at none of them (the driver looks at them).

## Questions
1. The gate-edge shot has only one token near the gate (tile 0 has no previous tile). Fine?

## Commit message
map3 r1: render the finished map to PNGs for review

New test city_render_test.dart draws CityMapView under the TV look on
the TV, tablet and phone-host frames with 2, 4, 6 and 8 players, plus
upper, lower and edge gate shots, and writes PNGs to MAP3_RENDER_DIR.
Each PNG is checked to decode and not be blank. No lib change.

## Status row
map3 r1: render test for the finished map (21 PNGs) done; the owner's side-by-side look at the PNGs is open.

## Delete
- none
