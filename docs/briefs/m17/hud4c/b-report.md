# hud4c b report

tests-first: the new test file city_hud_mount_test.dart needs the mounted HUD (stopTimer in the map slot, "5 of 8 locked in", game/totalSeconds fields), so it fails on the code as it was.

## Files changed
- packages/party_host/lib/src/ui/city_stop_view.dart: new fields game (1), games (5), totalSeconds (30); the map slot is a Stack of the map (static or StopRevealMap) and a CityHud fed by a CityHudInfo (locked = seats with locked, seats = seats.length, isReveal = reveal != null).
- packages/party_host/lib/src/ui/stop_seat_column.dart: no secondsLeft field, no timer Text; heightPx is the plan's list height; build is the seat list only.
- packages/party_host/lib/src/ui/city_stop_panel.dart: passes game: roundNumber, games: night.rules.nightGames, totalSeconds from gatePickDuration or stopDuration (import of city/gate_round.dart for gatePickDuration).
- packages/party_host/test/city/city_hud_mount_test.dart: new; 4 tests (rooms clear of tiles, strip, name pills, gate markers; stopTimer once; locked pill text; banner above).
- packages/party_host/test/city/stop_view_test.dart: timer text is now the digits '12'; the reveal reads the caption stopTimeUp "Time is up"; the "timer under the map" checks became "the dial stands in the map" (the dial is now inside the map slot) and the seats stay under it.

## Computed values
- Test party: secondsLeft 14 of totalSeconds 20, game 2 (games default 5); locked 5 of 8 seats, 2 of 4 seats.
- Phone Plaza pill: Fredoka half width 144 units, as city_marks_test.dart.
- Gate markers: the test font makes them far wider than Fredoka; the test narrows them to 0.6 of the Ahem width (estimate, named constant).

## Questions / not sure
1. The overlap test skips the gate markers for the "Time is up" caption (not one of the four pieces): with the test font a tablet 4-seat marker (x 370-506, y 222-234) meets it. Unknown with Fredoka.
2. The revealed case uses the static map (no before board), so StopRevealMap with the HUD is not mounted in the new file; stop_view_thumby_test.dart still covers StopRevealMap alone.
3. The 0.6 gate marker width share is my estimate.
4. Other old tests (thumby, banner render, flow4b, mount tests) needed no change: they find stopTimer (now the digits) and still pass.

## Suggestions
- Look at the renders for the legend vs the gate markers on the phone with real fonts.

## Commit message
hud4c b: mount CityHud over the stop map, drop the plain timer

CityStopView draws the CityHud in the map slot (static map and reveal)
and takes game, games and totalSeconds; CityStopPanel passes them.
StopSeatColumn loses its timer Text, so stopTimer is the dial digits only.
New city_hud_mount_test.dart checks the HUD rooms in the slot at the TV,
tablet and phone frames; stop_view_test.dart follows the dial.

## Status row
hud4c b: CityHud mounted over the stop map, plain timer removed, tests pass; open: real-font check of the gate markers, reveal map with HUD in the new test.

## Delete
- none
