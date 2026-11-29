# g3p1 report: pure gate-pick helpers (gate_round.dart)

## Summary

- Added `packages/party_host/lib/src/city/gate_round.dart`: `gatePickDuration`, `gateCardPrefix`, `gateWinnerOf`, `gatePickDue`, `gateRivals`, `gateCards`, `gateOn`, `gateTargetOfCard`. Each is documented. No wiring: nothing calls them yet.
- Added `packages/party_host/test/city/gate_round_test.dart` (new file, written first). 20 tests, all passing after the lib file was added.
- Checks: `tools/mine.sh` ran format, analyze, the touched test file and the churn revert: `OK 20 tests packages/party_host`, `RESULT: ok: 2 file(s) formatted, 1 package(s) analyzed, 1 package(s) tested`. `dart analyze` on the two files: No issues found. The runner's formatter reformatted `gate_round.dart` (multi-line list literal in `gateWinnerOf`); no logic change.
- The full suite was not run (the brief says the runner does it).

## Decisions

- `gateWinnerOf` returns the player whose `lastPlaces` value is 1 only when exactly one player has it; zero or two or more gives null. Reason: the brief's rule for a shared place 1.
- `gatePickDue` delegates to `gateOffered(game: round, gatesPlaced: gate == null ? 0 : 1, rules: night.rules)`. Reason: the rule is stated once, in `rules.dart`.
- `gateRivals` builds the `GateRoad` list in slot order from `night.playerIds` and `tilesBuilt`, then calls `gateTargets`. The Plaza and winner exclusions stay in `gateTargets`. No sorting, no cap (that is g3t).
- `gateOn` throws `ArgumentError` when the target has no token (no `!`). It does not check the Plaza or a full road; `board.placeGate` does that when placing.
- `gateTargetOfCard` returns null for the bare prefix `'gate:'` as well as for a non-gate card or null. Reason: an empty player id names no rival.
- `gatePickDuration` is written exactly as the brief gives it: `Duration(seconds: 10)`.

## Tests and values computed

- Winner: two players after one stub round, p1 is 1st, so `'p1'`. A team win with one winner (`teamWinners: {'p2'}`) gives `'p2'`. No round applied gives null. Team win with both players winning gives null. A drawn team round gives null. Nobody on place 1 (places 2 and 3) gives null.
- Due: with rounds 0 to `nightGames` (5), true only at round 3 (`gateGame`). False once a gate is placed. False on a kids night (`kids: true`) at its own `gateGame`.
- Rivals, 3 players: winner p2 gives `['p1', 'p3']`. Winner p1 with p2 at 5 tiles (roadLength - 1, next tile the Plaza) gives empty. With p2 at 4 tiles it gives `['p2']`. The 5-tile build (p2 bought 5 tiles from 5 stub rounds) succeeded, so the Bolts were enough.
- Cards: ids `gate:p2`, `gate:p3`; titles `Name p2`, `Name p3` with the `nameOf` given; default title is the id.
- Gate on p2 with 2 tiles built: roadId is p2's token road, tileIndex 2, kind `brokenBridge`. `board.placeGate` accepts it and `nextTileGated('p2')` is true.
- Target: `gate:p2` gives `p2`; `save` gives null; null gives null; `gate:` gives null.

## Self-check (review-rules part A)

1. Host setups: N/A. Pure helpers with no host or UI wiring; no test is needed per setup because nothing calls them yet.
2. Kept state: none. The helpers hold no state; the night's `lastPlaces` is read, not kept, here.
3. Combinations with the pause menu, away players, "Get ready", dropped link, results, leaving: N/A, no wiring. Note for g3t: `lastPlaces` is not saved, so after a restore `gateWinnerOf` returns null.
4. Folder: only the three allowed files changed.
5. Stops: none.
6. Looks: N/A, no UI.

## Questions and suggestions

1. `gatePickDuration` (10 s) repeats `CityRules.standard.gatePickSeconds`, which is also 10. Suggest `Duration(seconds: CityRules.standard.gatePickSeconds)` so the value is in one place. Not changed: the brief gives the literal.
2. `gateTargetOfCard('gate:')` returns null, a choice I made; say if an empty target should be returned instead.
3. `gateOn` on a rival whose next tile is the Plaza is not rejected here; `placeGate` throws `ArgumentError` for it. g3t should call `gateRivals` first.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

gate3a g3p1: pure gate-pick helpers in city/gate_round.dart

Adds gate_round.dart with the gate game's pure helpers: the winner
(one player on place 1), whether the pick is due (gateOffered), the
rivals and cards it offers, the gate it places and the target a card
names. Nothing calls them yet; the wiring is later jobs.
Tests in a new gate_round_test.dart (20 cases), written first.

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

- g3p1 done: pure gate-pick helpers in city/gate_round.dart with 20 tests. Open: no wiring; rival sort and cap (g3t); the pick duration could reuse gatePickSeconds.

## Delete — the files to delete, one `- path` line each (only files you may change), or `- none`. You can't delete files: the script deletes these after you finish.

- none
