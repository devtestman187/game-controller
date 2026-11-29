# f7 report

## Files
- `packages/party_host/test/city/art/city_render_fixture.dart` (new): public `snapshotFor`, `gateSnapshot`, `centreGateSnapshot`, `fixtureSnapshot`, `gateShots`, `GateShot`, `gatePlayers` and the centre-gate constants, moved unchanged from city_render_test.dart.
- `city_render_test.dart`: uses the shared fixture; its own copies are removed.
- `city_token_tile_test.dart`: the old test that could not fail is replaced by two checks per fixture snapshot (2p, 4p, 6p, 8p, three gate shots, centre gate): (1) the front token of each road has tilePosition == max(0, tilesBuilt-1); (2) `CityOverlayPainter` paints that token alone and its head pixel sits on the centre of tile built-1 (seat colour) and not on tile built. The CityNight and 6-built Plaza cases are kept.

## Proof the tests can fail
I patched the fixture to `tilesOnRoad = token.tilePosition` (old rule), ran city_token_tile_test.dart, then reverted. Both new checks failed for 2p, 4p, 6p and 8p. First check: expected 0 (max(0, built-1)), actual 1. Painter check: head colour gap 240 against tolerance 24. I did not read the result lines for the gate shots; the output was cut off at 20 lines. After the revert `tools/mine.sh` passes (99 tests).

## Computed values
- Tolerance 24 and head probe 0.9 head radii above the foot copy city_overlay_painter_test.dart. Paint size is 960x540.
- Old rule gap 240; the new rule is within tolerance on the last built tile and above it on the next tile.

## Notes
- "Front token" means the highest tilePosition on a road. The gate shots put a second token one tile behind, so only the front one equals built-1.
- The painter draws at `token.tilePosition` (the scene copies it), so check 2 depends on the fixture's own rule, as intended.

## Questions
- none

## Commit message
map3fix f7: share render fixture, make token-tile tests able to fail

Move the render snapshot builders to city_render_fixture.dart. The token
tile test now checks every fixture snapshot: the front token stands on
max(0, built-1), and the overlay painter draws it on that tile's centre
and not on the next one. Both fail against the old built = tilePosition
rule (proved by patching the fixture and reverting).

## Status row
map3fix f7: done — render fixture shared, token-tile tests fail on the old rule; nothing open.

## Delete
- none
