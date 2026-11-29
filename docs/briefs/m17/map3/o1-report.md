# map3 o1 report: the overlay on the iso stage

tests-first: the new overlay tests are a rewrite of the old file (same name, as the brief names it); the rewritten tests would not compile or pass on the old overlay.

## Files changed
- `city_scene.dart`: `CityTokenScene` = playerId, seat, roadId, tilePosition, absent. `CityGateScene` = isOpen, roadId, tileIndex. Removed `CityChipScene`, `chips`, the chip consts, `cityConeRiseTiles`, `cityColouredSlots` and the layout parameter of `CityScene.from`. The strip sorts by Bolts descending, then playerId. The Plaza doc comment is fixed; `isComplete` unchanged.
- `city_overlay_painter.dart`: rewritten. Fields `phone` (false) and `pixelRatio` (1.0). Order: tiles back to front over all roads, gate, cone, tokens, names, strip, gate marker. New consts `cityRoadTileCount` 5, `cityPlazaTileIndex` 5, `cityConeRiseUnits` 120, `cityConeHalfUnits` 22, `cityTokenHeadUnits` 30. Kept the `tokenRadius` getter (head radius with the dp floor) for the token-floor tests.
- `city_map_view.dart`: `CityScene.from(snapshot)`; removed `_withoutChips` and `cityChipMinTileSize`; passes `pixelRatio` to the painter.
- `city_tokens.dart`: emptied to a two-line library stub, because I cannot delete files. Listed under Delete.
- Tests: `city_overlay_painter_test.dart` (rewritten), `city_scene_test.dart`, `city_frame_test.dart`, `city_map_view_test.dart`, `city_map_view_scale_test.dart` (chip tests replaced by strip tests; token-floor tests kept).

## Computed values
- Overlay draw-call budget: 8 characters, 40 road tiles, names and the strip at 1920x1080 measured 2008 calls (menu) and 1988 (tv). `overlayDrawCallBudget` = 2510 (about 25% above 2008). The old budget was 93, so the new overlay makes about 27 times as many canvas calls.
- Tile probe: 8 px below a tile's centre at 960x540 (stage unit 0.5). Tray pixel 0x3D3592 and cream match exactly. The Centre Plaza name pill covers the last tile (index 4) of candy-harbour, candy-harbour-lane and pepper-park-lane, so counts over all roads use canvas calls: N tiles x calls of one unbuilt tile (20 for 4 and for 2 players, 40 for 8).
- Probe 8 px above the centre of the last tile of pepper-park gave 0xFFF6E3 (the pill), not a tile colour.

## Self-check
1. Host setups: `phone` is false by default. `CityMapView` has no phone flag to pass; see question 1.
2. No kept state; the scene is a pure function of the snapshot (`city_scene_test`: same snapshot, same scene).
3. Pause menu, host away, "Get ready", dropped link, results and leaving: not touched; this is the board's art only. An absent player's character is dimmed by `paintCityCharacter`.
4. Only allowed files changed.
5. No stop needed.
6. Menu and tv looks are both run in every overlay pixel test. The token head size comes from stage units, with a dp floor from the view.

## Questions
1. `CityMapView` cannot tell the phone-host frame: `HostFrameInfo` has no phone flag, so the view never passes `phone: true` and the phone frame shows district names. Who decides, and from what?
2. About 2000 canvas calls a frame is a lot (text layout for names and strip dominates). Check cost on a real TV; the static cache does not cover the overlay's tiles.
3. The token tests probe the head's centre colour with a tolerance of 24; the accessory could cover it for other seats.

## Commit message
map3 o1: iso overlay with tiles, characters, names and Bolts strip

CityOverlayPainter draws every road's five tiles back to front on the
iso stage, the broken-bridge gate and marker, the cone, each player's
own character by seat colour, the names and the Bolts strip. Chips and
city_tokens.dart go. CityScene.from no longer needs a layout, the strip
ties break by player id, and the draw-call budget is now 2510.

## Status row
o1 done: overlay paints iso tiles, gate and marker, cone, characters, names and strip; chips removed. Open: the phone flag is never set by CityMapView, the overlay costs about 2000 canvas calls a frame.

## Delete
- packages/party_host/lib/src/city/art/city_tokens.dart
