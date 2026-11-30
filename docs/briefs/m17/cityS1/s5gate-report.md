# cityS1 s5gate report

## Summary
- New file `packages/party_host/test/systest/gate_test.dart`: two system tests, scenario 5, on `CityRig` (3 remote phones + local player, mounted `NightScoreboardScreen`). No lib change, no rig change.
- Games 1 and 2: everyone saves (roads empty, Bolts high). Game 3 (the gate game, `rules.gateGame`) has a sole winner and the rival second.
- Test 1, "a local winner gates a remote rival": local player wins, picks `phone-1` on the panel (`rig.gatePick`).
- Test 2, "a remote winner gates by wire": `phone-1` wins, picks `phone-2` by `ChoicePickMessage` on the gate offer; the local player and `phone-3` are bystanders.
- Both check: the pick round is open and only the winner is asked (`gatePicker`, no other phone offered a `gate:` card); key `gateBanner` is on the mounted screen during the pick and after the placing; the gate is on the rival's road at its next unbuilt tile; only the rival's `nextTileGated`; the rival phone's Build card is "Open gate" (`ShopText.openGate`, enabled) while every other phone's is "Build" (titles differ); gate offers went to exactly one phone (winner) in test 2, to none in test 1; the rival's pick opens the gate once (one `openedGate` reveal, `gateOpen`, no tile built); Bolts equal the hand count; no exception.
- Banner: it is on this screen (CityStopPanel), so it is asserted, not just state. It needs one `tester.pump()` after the stop opens (the state changes after the last pump of `play`); without it the first draw is missing.
- Computed values: no number is computed by hand beyond `rig.expected` (placement Bolts from `placeBolts`, 3 players: 3/2/1 points by order, games 1 and 2 with Save bonus); the gate tile index is checked against `tilesBuilt(rival)` (0).
- Checks: `flutter test gate_test.dart` run 3 times (twice direct, once in `tools/mine.sh`): 2 tests pass each time. `tools/mine.sh`: ok.

## Tests and what each guards
1. Local winner: the panel pick reaches the board; the remote rival (and only it) gets the open-the-gate card.
2. Remote winner: the wire pick on the `gate:` offer reaches the board; same offer checks; a remote bystander and a local bystander get the plain card / panel.

## The ONE mutation
`packages/party_host/lib/src/city/stop_controller.dart:244` (`nextTileGated: night.nextTileGated(playerId)` in the per-seat card build): change to `nextTileGated: false`. The rival's offer then carries "Build" instead of "Open gate" and both tests fail on the card title wait.

## Bugs found
None. No test is skipped.

## Self-check (review-rules part A)
1. Hosts: phone host (local player + phones over WebSocket), both tests. TV host, "Show on this device", joined phone, older peer: not covered by this scenario.
2. Kept state: the gate starts at the pick in game 3, ends opened at the stop's reveal; checked in both tests.
3. Pause, host away, away player, dropped link, results: not in scenario 5 (7 covers drops).
4. Only `gate_test.dart` and this report.
5. No stop needed.
6. Looks: menu look only (the rig's default, 1200x540 frame); TV look not covered, the banner is covered per look by `test/city/city_stop_gate_pick_test.dart`. No fixed pixel height in the test.

## Questions / suggestions
- The rig could pump once after `play` when mounted so a test need not add its own `tester.pump()`.

## Commit message
cityS1: system test for the gate (banner, gate, open-the-gate card)

Scenario 5: a local winner and a remote winner (by wire) gate a rival
in game 3. Checks the gate banner on the mounted screen, the gate on the
rival's road, that only the rival's phone gets the open-the-gate Build
card, and that the gate opens once. Tests only, no lib change.

## Status row
cityS1 s5 gate_test.dart done (local and remote winner, 2 tests pass, stable); no bug found; TV look not covered.

## Delete
- none
