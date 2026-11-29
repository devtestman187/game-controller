# g3p2 report

## Summary

StopController now runs a 10 s gate pick round before the Builds when the gate winner (sole place 1, present, new app, with rivals) is due a gate in round == gateGame. A picked rival gets the gate on their next unbuilt tile; no pick means no gate. Opening a gate (Build on a gated next tile with a tile's Bolts) now spends tileCost and opens the gate; no tile is laid.

- stop_controller.dart: `StopRounds.nameOf` (default id), pick phase (`_startGatePick`, `_endGatePick`, `_startBuildRound`, `_begin`), `_apply` spends and opens the gate. `result` completes only when the build round closes.
- city_stop_provider.dart: passes `nameOf` from NightText.playerName.
- shop_text.dart: `gatePickTitle = 'Gate a rival'`.
- stop_gate_test.dart (new, 13 tests) and stop_controller_test.dart (the old "Open gate" test now expects bolts - tileCost and gateOpen true, which is the new rule).
- Checks: tools/mine.sh OK, 95 tests in party_host, analyze clean.
- Computed values: none beyond rules (tileCost, saveBonus, gatePickDuration 10 s, stopDuration 30 s).

## Decisions

- Timeout is tested by closing the round with no pick (same outcome as a timeout: default null), not by a fake timer.
- A pick with byDefault true places nothing.
- `_present` is kept as a field so the build round starts after the pick.

## Self-check

1. Host setups: new-app winner (pick test), old-app winner (listsChoices false test). TV/PC and joined-phone differ only by `listsChoices`; not separately tested.
2. Pick starts at start() and ends when its round closes; nothing going on = no pick (other round / gate placed / kids / tie tests).
3. Pause/resume in pick and cancel during pick tested; the pause menu wiring is unchanged (`onRound` is called for both rounds). Absent winner: not in present, no pick (not separately tested). Not tested: dropped link.
4. Only allowed files changed.
5. No stop needed.
6. No UI change.

## Questions

1. The host-phone panel (city_stop_panel) was not checked to confirm it re-reads `controller.round` after the pick round is replaced.

## Hand-over

Job g3t (sorting, 6-rival cap) can build on gateRivals unchanged.

## Commit message

gate3a g3p2: gate pick round and opening a gate costs Bolts

StopController runs a 10 s pick round for the sole gate-game winner on a
new app, places the gate on the picked rival's next tile, then starts the
usual build round. Opening a gate spends a tile's Bolts and opens it.
StopRounds gets nameOf for the cards; ShopText gets gatePickTitle.

## Status row

g3p2 done: gate pick round, gate placement and paid gate opening in StopController; open: host-phone panel check, rival cap and sorting (g3t).

## Delete

- none
