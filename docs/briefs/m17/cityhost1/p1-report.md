# cityhost1 p1: city map token floor and chip threshold in real dp

## Summary

- `CityMapView.build` reads `HostFrameInfo.maybeOf(context)?.scale ?? 1.0`. The token floor is passed to the painter as `cityMinTokenDiameterDp / scale` (frame px). Chips drop when `layout.tileSize * scale < cityChipMinTileSize` (dp).
- Both constants keep their values (24 and 20). Their doc comments now say real dp and how the scale applies.
- New file `city_map_view_scale_test.dart`: 4 tests, each run in both looks (menu and TV) over 5 frames (landscape phone 1200x540 at 0.667, tablet 960x600 at 1.33, TV frame 960x540 at 2.0, the same TV frame with no HostFrame, and phone portrait 360x640 with no HostFrame).
- Tests first: before the lib change, the 4 scale tests failed (e.g. token radius 12.0 against a floor of 17.99 on the landscape phone). After it, `tools/mine.sh` reports 16 tests OK.
- `city_map_view_test.dart` is unchanged; its scale-1 tests pass as they were.
- Not done: no mounting in a screen, no "Try the map" entry, no change to `city_painter.dart`, `rules.dart`, the snapshot or any wire file.

Decisions:
- The test frames use `HostFrameInfo(scale:, frame:, child: SizedBox.fromSize(size: frame, child: CityMapView))`, with `pumpHostLook(size: frame)`. A null scale mounts the view with no HostFrame (the scale reads as 1).
- The scale test file has its own copies of `_snapshotFor`, `_pump`, `_overlay` and `_board` (the originals are private to `city_map_view_test.dart`, and the rules allow only three test files).

Computed values (hand calculation from `city_layout.dart`, then confirmed by the test run; frame px unless marked dp):
- 8 players, 1200x540 frame: tile 28.87 (fitsApart 45.36 x 0.9 / sqrt 2; the nearest point is the 0.2 point on the vertical spoke, 45.36 px from the Plaza). At 0.667: 19.25 dp < 20, so chips are hidden. The run printed `tile 19.254 dp`.
- Token floor on that frame: 24 / 0.667 / 2 = 17.99; radius 12.0 on the base, max(28.87 x 0.32, 17.99) = 17.99 with the fix.
- 8 players, 960x540 frame (same box at two scales): tile 26.1 (nearest pair is 0.2 points on the 0 and 45 degree spokes, 41.04 px; fitsApart 41.04 x 0.9 / sqrt 2 = 26.1). At 2.0: 52.2 dp, chips shown (8 chips). At 0.667: 17.4 dp, chips hidden. The layout size does not change with the scale.
- 8 players, 960x600 tablet frame: tile 27.8 at 1.33 gives 37.0 dp, chips shown (not separately asserted; covered by the frame loop).
- 8 players, phone portrait 360x640 (no HostFrame): tile 17.4 dp, chips hidden (matches the existing test).
- Number badges: 2 tokens carry one in every frame (the count the existing phone test asserts); it holds whether the chips are shown or not.

Self-check (review-rules part A):
1. Host setups: TV frame at 2.0, tablet at 1.33, landscape phone at 0.667, phone portrait with no HostFrame. Test: `city_map_view_scale_test.dart` "8 players keep tokens at least 24 dp wide in every frame and look" and "chips are dropped exactly when a tile is under 20 dp...".
2. Kept state: the layout cache and the static image are keyed on size and board as before; the scale is not stored. Test: existing "builds the static layer once per size" in `city_map_view_test.dart` passes.
3. Combinations: the view has no pause, away, results or leave paths; the scale only changes the two thresholds. Not applicable beyond that.
4. Files: only the three allow-listed files and the report.
5. Stops: none.
6. Every look: each scale test loops `forEachLook` (menu and TV). No fixed pixel height for a look-sized widget.

## Hand-over

- `tools/mine.sh`: OK, 16 tests, 1 package analyzed (`dart analyze` clean on `packages/party_host`). Last run after the final lib change.
- The formatter adjusted the new test file (it reported formatted files) on the first run; the rest is as written.

## Commit message

city map: chip and token floors in real dp via the frame scale

The city map's token floor (24 dp) and chip threshold (20 dp) were
compared against frame px, so on a scaled HostFrame they were off by the
frame scale. CityMapView now reads the HostFrameInfo scale (1 outside a
frame): the token floor is divided by it before the painter uses it, and
the chips drop when tile x scale is under the threshold.

On the 1200x540 landscape phone with 8 players the tile is 19.3 dp, so
chips hide and the number badges stay. The constants keep their values.
New tests cover five frames in both looks.

## Status row

cityhost1 p1 done: city map token floor and chip threshold are in real dp, scaled by the HostFrame scale (new scale tests, 16 OK). Open: the cache job (p2), mounting in a screen, and the "Try the map" entry; the painter's doc still says "logical pixels" (outside allow:).

## Delete

- none

## Questions

1. `city_overlay_painter.dart:31-34` says `minTokenDiameter` is "in logical pixels"; it now gets frame px. It is outside `allow:`, so I did not edit it. Please fix the wording in p2 or a later job.
2. The 8-player landscape phone hides chips (19.3 dp). That follows the owner's rule; if the owner wants chips there, the threshold (20) or the layout would need to change, which is a design call.
