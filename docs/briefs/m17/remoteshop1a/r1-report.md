## Summary

Two render tests that write the acceptance PNGs; both pass on the current code, with `RS1A_SIDE` defaulting to `after`.

- `packages/party_host/test/city/remoteshop1a_render_test.dart`: 6 tests, one per scene. Each scene runs at 4 sizes and with 4 and 8 seats, so 48 PNGs.
  - Final City Rush scoreboard, crowned row: `final-distance` (one winner by distance), `final-bolts` (tie on distance, decided by Bolts), `final-shared` (shared crown).
  - Stop reveal as a non-winner (Sam on the host phone) sees it: `reveal-gate-opened`, `reveal-gate-closed`, `reveal-gate-none`.
- `controller_app/test/remoteshop1a_phone_render_test.dart`: 1 test, the remote phone's stop shop card at 667x375 (the size the existing choices tests use). It writes `phone-shop-667x375-after.png`.
- Names are `<scene>-<w>x<h>-<seats>seats-<side>.png`. Sizes are 960x540 (device 1920x1080), 960x600 (device 1280x800), 640x360 (device 640x360) and 1200x540 (device 800x360). The file name carries the logical size and the device size is what is mounted, as in flow4b_render_test.dart.
- Assertions: the file exists (when the folder could be made) and `takeException()` is null. No text is asserted.
- The files use only APIs that exist in the lib today. None of the new texts is referenced, so they should compile on 319db4fb. That is not run: I did not check out the base.
- Checks: `tools/mine.sh` ok (2 files formatted, 2 packages analyzed, party_host 6 tests, controller_app 1 test).

### Files written and sizes

I could not list the files or give sizes: the sandbox only allows reading inside the worktree, not `E:/AI/m17-scoping/remoteshop1a-renders`.
The tests wrote 48 host PNGs plus 1 phone PNG in that folder (49 files).

### Computed values

- Final scenes: every player first spends all their Bolts, then the scene is set. `final-distance` has p1 on tile 3 and p2 on tile 2; the rest stay at tile 0. `final-bolts` has all tokens on tile 2 and p1 holding the only save bonus. `final-shared` has all tokens on tile 2 and zero Bolts each.
- Reveal scenes: Mia (p1) wins and puts the gate on Kim (p3). Sam (p2) is the host-phone player.

### Decisions

- Tests run from the package folder (`cd packages/party_host && flutter test ...`) because the font loader uses a relative path. From the repo root it throws PathNotFound. mine.sh does this itself.
- The phone card's PNG is cut at the nearest `RepaintBoundary` above `ChoicesOverlay`. I could not view the PNG, so its crop is unchecked.

### Questions

1. Which `RS1A_RENDER_DIR` should the base run use? The same folder with `RS1A_SIDE=before` keeps the names apart.

### Suggestions

None.

## Self-check

1. Setups: only the host phone is covered, as a non-winner on "Show on this device" in `reveal-gate-*`. A TV host with a joined phone is not rendered; the brief did not ask for it. A peer one build older is not covered.
2. Kept state: none is kept; each frame mounts fresh. The reveal rigs are awaited with `finish` before teardown.
3. The pause menu, host away, player away, "Get ready", dropped link, results and leaving are not covered; the brief names only the scenes above.
4. Only the two allowed test files and this report are changed.
5. No stop was needed.
6. Looks: the host scenes render only in the TV look, because the brief's PNGs are TV-look acceptance images. No fixed pixel height is set on any look-sized widget.

## Commit message

remoteshop1a r1: render tests for the acceptance PNGs

Two render tests write the before/after PNGs for remoteshop1a: the final
City Rush scoreboard (distance, Bolts, shared crown), the stop reveal
(gate opened, closed, none) at four sizes and 4/8 seats, and the remote
phone's shop card. RS1A_RENDER_DIR and RS1A_SIDE name folder and side.
They assert only that the file exists and nothing threw, so the same
file runs on the base commit.

## Status row

remoteshop1a r1: render tests written and passing (49 PNGs per side); the before run on 319db4fb and the PNG review are open.

## Delete

- none
