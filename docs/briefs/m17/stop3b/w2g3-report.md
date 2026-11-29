# w2g3 report: the host phone's own player at the stop

## Summary

The host phone's own player now joins the stop's ChoiceRound as a local player. A `LocalShopPanel` stands beside the map. An old-app phone is reported as not listing the choices capability.

- `city_stop_provider.dart`: `realIds` holds every non-simulated player, local ones too. A second set, `localIds`, goes to `ChoiceRound(localPlayers:)`. `StopRounds.listsChoices` is true for a local id. For any other id it is true only when the controller lists `Capability.choices` in `host.server.snapshot.controllers`. An old app, or an unknown id, gets false.
- `city_stop_view.dart`: new `Widget? localPanel`, shown in a 300 frame px `stopLocalPanel` slot.
  - Wide body: the right column is the panel. The left column is the map (flex 3) over the timer and seat list (flex 2), and the seat list scrolls.
  - Narrow body (under 640): the map is on top. Under it the seat column and the panel stand side by side.
  - With no panel the layout is the old one. The narrow path is the same widgets, only moved into `_mapOver`.
  - The file ends at 206 lines, so no `city_stop_seats.dart` was needed.
- `city_stop_panel.dart`: while the round is open, the panel builds a `LocalShopPanel` for the first seat that is in `round.players` and `round.localPlayers` and whose player is local.
  - `onPick` calls `round.pick(id, pickId, count, locked: false)`.
  - `onLock` calls it with `locked: true`.
  - `onChange` calls it with `locked: false`.
  - There is no panel after the round closes, and `_store` ignores a closed round.
- Tests:
  - `city_stop_mount_test.dart`: 1 widget test and 3 new provider tests. I also replaced the old "only local or simulated gives no rounds" test with a simulated-only test.
  - `stop_view_test.dart`: 4 new tests.
  - `tools/mine.sh` result: `OK 25 tests packages/party_host`, format and analyze clean.

## Values computed for expectations

- The widget test picks Build once (count 1). The reveal row is `ShopText.row('Mia', ShopText.counted(ShopText.build, 1, night.rules.tileCost, ShopText.currency))`, read from the night, not hard-coded.
- The unlocked-not-defaulted check pumps `stopGrace + 1 s` (9 s, under the 30 s stop). `lockedIds` is then `{'p2'}`: the away phone was defaulted and the unlocked local player was not. After the lock tap it is `{'p1', 'p2'}`.
- View layout: map width is at least 400 frame px at the two 960 px frames. The lock button's height times the scale is at least 48 minus 0.05 dp, as in the w2g2 panel test.
- The `StopRounds` clock in these tests is the fake `_startMs` of 1000.

## Self-check (review-rules part A)

1. Every host setup:
   - A host with only the local player runs the stop: provider test "a host with only the local player runs the stop".
   - A joined phone, a local player and a simulated player in one round: "a simulated player is no seat of the round".
   - A peer one build older: "listsChoices: true for the local player and a capable phone, false for an old phone".
   - A TV or PC host with no local player: the existing mount tests, with `localPanel` null.
   - A phone on "Show on this device": not exercised. The brief names no separate case.
2. Kept state is the local pick in the panel State, bound to its round. A new round resets it. It ends when the round closes. With nothing going on (no round) `_localPanel` returns null. Test: the widget test checks that `stopLocalPanel` is gone after close.
3. New state against other states:
   - The pause menu, the host away, a player away and a dropped link are not covered by a new test, apart from the 9 s pump showing that the local player is never defaulted by the away timer while a phone is.
   - "Get ready" is not covered.
   - The results and leaving: the reveal after close is covered, and the panel is gone.
4. Stayed in the allow list.
5. Stopped on one point: the stop controller does not use `listsChoices` yet (see Questions).
6. Every look: `stop_view_test.dart` runs `forEachLook` at all three frames and at 480x540 narrow. There is no fixed pixel height for the panel; it takes the height it is given.

## Decisions

- `ChoiceRound` does not expose a held pick, only `lockedIds`. The pick is kept in `_CityStopPanelState`, as the brief allowed.
- Lock in with nothing picked does nothing, because the round has no pick to lock. The default Save applies at the end.
- The local seat is found from the roster (`players[id].local`) as well as `round.localPlayers`. The mount tests' fake `roundFor` has no `localPlayers`, so those tests are unchanged.
- Both the narrow and the wide layout use the same 3:2 height split of the map and the seats.

## Questions

1. `StopController._cardsFor` does not pass `listsChoices` or any Roadworks card to `stopCards` yet. So "an old phone gets no Roadworks card for the last place" is tested at the `listsChoices` answer only, not at the card list. Roadworks needs wiring in `stop_controller.dart`, which this job may not touch.
2. `city_stop_mount_test.dart` is 582 lines, over the 500 limit for tests. The allow list names no new test file, so I extended the file. Should the new group move to a new file in a later job?
3. The panel keeps the pick in State, so a pick refused by the round (a disabled card) would still show as picked. The panel's own cards do not call `onPick` for a disabled card, so this should not happen.

## Hand-over

- Not run: any app, emulator or device. The look of the panel beside the map at real sizes needs a device check.
- `tools/mine.sh` was run twice. The first run failed on a missing `protocol` import, which I fixed. The second run was clean.

## Commit message

stop3b: host phone's own player joins the stop with a local shop

The stop's round now seats the host phone's non-simulated local player
as a local player (no away timer, picks through ChoiceRound.pick).
CityStopView takes an optional localPanel standing in a 300 px right
column; CityStopPanel mounts a LocalShopPanel for the local seat.
StopRounds.listsChoices is true for the local player and for phones
listing the choices capability, false for old apps.

## Status row

stop3b w2g3 done: host phone's local player picks at the stop through a LocalShopPanel; open: StopController does not yet offer Roadworks through listsChoices, and city_stop_mount_test.dart is over 500 lines.

## Delete

- none
