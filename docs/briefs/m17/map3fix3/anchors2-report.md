# anchors2 report

## Files changed
- packages/party_host/lib/src/city/art/city_gate_art.dart: new public `cityGateSignSide(roadId, tile)` (tile 0 -> +1, else opposite the previous tile's screen dx); `_poleBase`, `cityGateSignPoints`, the pole, the sign and the pennant (flies toward the side) follow it.
- packages/party_host/lib/src/city/art/city_gate_anchors.dart: regenerated table (80 entries).
- packages/party_host/test/city/art/gate_anchor_search_test.dart: pole/sign/pennant box mirrored by side (30..66 across, pennant included); badge rects of every frame on every head the search keeps clear; roof zone takes a stage; generator is `_writeTableAndListing()` called from `main()` only when GATE_ANCHORS_WRITE is set (no no-op test); new replay test `_clashesOn` runs the committed table through the production `cityGateMarkerRect` on the real stage of all 3 frames (heads ring 37.2, badges, roofs, gate diamond, sign hull, pole box, Plaza and district pills, HUD rooms, stage 10..1910 x 10..925).
- packages/party_host/test/city/art/city_gate_test.dart: two tests: own-token head clear of every sign point (gate tiles 0-4, 8 roads, 3 frames, ring 37.2), and the side rule.
- docs/briefs/m17/map3fix3/anchors2-listing.md: generated listing.

## Results
- tools/mine.sh: format, analyze, 16 tests in party_host pass (replay test included, so the committed table is clash-free on all 3 frames under these rules).
- Entries over 300 units (FLAG, 7): cog-hill-lane 3 (355), pepper-park 0 (350), cog-hill 1 (350), pepper-park 1 (350), cog-hill 0 (341), pepper-park 2 (330), pepper-park-lane 3 (330). Standard and phone anchors are equal in all 40 entries. Anchors1 had 8 over 300; cog-hill-lane 3 and cog-hill 1 grew (345 -> 355, 320 -> 350).
- Computed values: sign ring 37.2 = 30 x 1.24; own head at tile center minus 27 units; sign side -1 tiles are those whose previous tile lies to the right.

## Questions
1. city_gate.dart is not in my allow list, so `paintCityGate` still passes only the cell to `_paintBridge`; the side is found by looking the cell up in the roads' tiles 0-4 (`_signSideOn`). The 40 gate cells are distinct, so it is exact, but a roadId parameter would be cleaner.
2. "Hanging plank follows the side": the plank hangs from the diamond's plank edge and has no left/right choice, so I did not change it.
3. The head test's parked file only covers heads and the tail; roofs, badges, sign and pills in the replay come from the brief's list. The tail is not replayed (the pill has no tail).
4. I did not run the new tests against the old table to see them fail; the sign tests could not fail on the old art only if the side was +1 everywhere (the new own-head test needed the side logic).

## Commit message
map3fix3 anchors2: sign side and head-rule search

The gate pole, sign and pennant stand on the side away from the road's own
token (cityGateSignSide). The anchor search now keeps every frame's badge clear,
mirrors the sign box by side and takes the roof zone per stage. A replay test
checks the committed table on all 3 frames with the production pill rect. Table
regenerated; the generator no longer runs as a test. 7 entries are over 300.

## Status row
anchors2: sign side away from the own token, search equals the head-rule replay, table regenerated; open: 7 entries over 300 units, city_gate.dart still looks the side up by cell.

## Delete
- none
