## Summary

New file packages/party_host/test/systest/night_end_restart_test.dart (3 systest tests, CityRig, 1 local player + 2 WebSocket phones). No lib or rig change. All 3 pass; run twice (stable, 00:18 each); tools/mine.sh OK (format, analyze, 3 tests).

Tests and what each guards:
1. "the last game pays double and its stop ends the night with the crown on the City Rush champions": hand-kept Bolts (place Bolts 5/3/2, game 5 doubled to 10/6/4, lastGameMultiplier 2); game 5 pays each seat once; before the last stop `nightFinalProvider` is false and no `nightCrown-<id>` on the mounted scoreboard; after the stop `stopCommitted(5)`, final true, crowns exactly on `night.champions()`, `finalChampions` equals them, no stop runs. Gate game 3 is won by phone-1 and gated by wire (phone-1 gates phone-2).
2. "a host restart after the last stop keeps the crown...": DiskPrefs, second CityRig with isNewNight false and mount. Night loads with 5 games, stop 5 committed, same Bolts, tiles, champions, final true, crowns shown again; `cityStopProvider.run(5, flow)` returns with no stop state and no scheduled reveal; Bolts unchanged.
3. "after the night is over a new night starts with fresh Bolts and no crown": `partyNightProvider.end()` clears the City night; `start` again gives a new CityNight (not same), 0 games, not over, not final, Bolts 0, no crowns, and it takes a round.

Computed values: place Bolts 5,3,2 (rules.dart:60-63); last game x2 = 10,6,4; fresh Bolts 0. Other expectations are the rig's hand count (`rig.expected`), not fixed numbers.

Mutation (the one guard): in packages/party_host/lib/src/night/night_final.dart:18 drop `|| city.stopCommitted(night.rounds)` (return true when `night.isOver`): the main test's "no final / no crown before the last stop" expectations fail. (Alternative: city_stop_provider.dart:125 remove `if (night.stopCommitted(round)) return;` fails test 2.)

Bugs found: none.

Decisions: games are all solo rounds (team round is covered by the frame test). Only the menu look is used: the scoreboard crown and Bolts are look-independent logic here; TV look is not run (not asked).

Self-check: 1 phone host with 2 remote phones: all three tests; TV host, "Show on this device", old peer: not in this scenario. 2 night state starts/ends: tests 1-3 (stop commit, end, start). 3 pause/away/results: not covered here; leaving = test 3. 4 only the allowed files. 5 no stop. 6 look: menu only.

## Hand-over

Scenario 6 is covered. Open: TV look of the crown and a restart in the middle of the last stop (the frame test covers a mid-stop restart at round 2).

## Commit message

systest: night end, crown and restart after game 5

Three City Rush system tests with remote phones: the last game pays
double and its stop commits the night, the crown follows the City Rush
champions; a DiskPrefs host restart after the last stop keeps the crown
and runs no stop or pay again; a new night then starts with fresh Bolts.

## Status row

cityS1 s6end: night end, crown, restart and new night tests done (3 pass, no bug); TV look of the crown open.

## Delete

- none
