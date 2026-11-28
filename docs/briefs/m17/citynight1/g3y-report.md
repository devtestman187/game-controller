# citynight1 g3y report: City night saved and restored; late join; absent tokens

## Summary

- `city_night.dart` (356 lines, under 380): added `lateJoin`, `setAbsent`, `isAbsent`, `toJson`, `tryFromJson`.
  `start` now builds its board through `_boardOf`, shared with `tryFromJson`. Top-level JSON readers
  (`_tokensFromJson`, `_boltsFromJson`, `_gateFromJson`, `_stringList`, and others) sit at the file's end.
- `city_night_save.dart` (new, 50 lines): `CityNightSave(SharedPreferences)` with key `party_city_night_v1`,
  `load`, `save`, `clear`. No riverpod, no `night/` import.
- `city_night_test.dart` (372 lines): three groups added (toJson/tryFromJson, late join, absent tokens).
- `city_night_save_test.dart` (new, 68 lines): save, load and clear through `SharedPreferences.setMockInitialValues`.
- Test count: `tools/mine.sh` reported `OK 40 tests packages/party_host`. The mine run does not list per-test results,
  so I did not count the new tests separately.
- No change to `NightSave`, `night_state.dart`, `MatchSnapshot` or any `night/` file. No version bump: the key
  `party_city_night_v1` is new, so nothing older needs reading.

## Changes by file

- `packages/party_host/lib/src/city/city_night.dart`
  - `lateJoin(playerId)`: first start road in `_allStarts` order with no token; token at `lateJoinTilePosition` of
    present tokens, or of all tokens when none is present; 0 Bolts; the player joins `_playerIds`. Throws `StateError`
    for an id already in the night or no free road.
  - `setAbsent(playerId, absent)`: replaces the token with the flag set. Throws `ArgumentError` for an unknown id.
  - `isAbsent(playerId)`: false for an unknown id.
  - `toJson()`: keys `gamesPlayed`, `kids`, `owners` (player ids in slot order), `tokens`, `bolts`, `gate`.
    `gate` is null or `{roadId, tileIndex, kind, open}`.
  - `tryFromJson(json, {decider})`: returns null for any missing key, wrong type, unknown gate kind, a token off a
    start road or on a road another token holds, a token or gate off the tiles, Bolts not matching the owners, more
    players than the 8 starts, or games played outside 0..nightGames. Restores the gate with `placeGate`, and
    `openGate` when it was open.
  - `start` passes `List.of(distinctIds)` so late joins can grow `_playerIds`.
- `packages/party_host/lib/src/city/city_night_save.dart` (new): `load` clears a corrupt or finished save through
  `unawaited(remove)`, as `NightSave` does. `save` and `clear` return `Future<void>` so tests can await them;
  `NightSave` returns `void` with `unawaited` inside. This is a deliberate difference.
- `packages/party_host/test/city/city_night_test.dart`: the imports gain `dart:convert`. The new groups are listed below.
- `packages/party_host/test/city/city_night_save_test.dart` (new): the five save-file tests listed below.

## Tests and computed values

toJson / tryFromJson (`city_night_test.dart`):
- Round trip of a 3-player night: `applyRound` gives p1 5, p2 3, p3 2 Bolts; p2 moved to tile 3 on `candy-harbour`;
  p3 absent; gate on `candy-harbour` tile 2, `potholeField`, opened. Expected values read back exactly as set.
  Passes through `jsonEncode`/`jsonDecode`.
- Kids night keeps `kidsPreset` true.
- No gate: `board.gate` null, `gateOpen` false.
- `null`, `'not a night'` and `{}` give null.
- Night JSON with `gamesPlayed` removed gives null.
- A token on `nowhere-street` gives null.
- Bolts with an extra `ghost` key give null.

Late join:
- 2 players: p1 moved to 3, p2 to 4. `lateJoin('p3')` returns `pepper-park` (corners[2]), tile 3 (min of 3 and 4), 0 Bolts.
- Same, with p1 absent: tile 4 (only p2 is present).
- Both absent: tile 3 (min of all tokens).
- 8 players, `lateJoin('p9')` throws `StateError`; no token is added.
- `lateJoin('p1')` throws `StateError`.

Absent tokens:
- Absent p1 at tile 0; `moveToken('p1', 3)` leaves tile 0; after `setAbsent(false)`, tile 3.
- `setAbsent('ghost', true)` throws `ArgumentError`.

Save file (`city_night_save_test.dart`, mock prefs):
- Save then load: p1 5, p2 3 Bolts.
- Clear: key null afterwards; load null.
- Nothing saved: load null, key stays null.
- `'{not json'` saved: load null, key cleared (checked straight after `load`, which passed).
- 2-player night played to `CityRules.standard.nightGames` (5): load null and key cleared.

## Hand-over

- Gates: `mine.sh` ran format, analyze (package `party_host`, clean after the fix below) and the package's tests.
  All 40 passed.
- Analyze fix: a first draft used `tokens:` and `decider:` named constructor parameters, which the analyzer flagged
  (`prefer_initializing_formals`). Restored `required this._tokens` and `required this._decider`, which are the
  original form and give the named parameters `tokens` and `decider`.
- Not run: `tools/check.sh` (the script runs it after this job), and no new test was shown to fail on the code as
  it was. The runner's churn/fail check was not reported in the mine output.

## Self-check (review-rules part A)

1. Host setups: the City night has no host-kind branch in these files. Nothing here depends on TV or phone setup.
2. Kept state starts and ends: `CityNightSave.save` writes after a change; `clear` ends it; a corrupt or finished save
   is cleared by `load` (save-file tests). With nothing saved, `load` is null (save-file test).
3. Combination with the pause menu, host away, player away, "Get ready", dropped link, results and leaving: not wired
   in this job (stop3a w2d does that). The absent flag is covered by the absent-token test and the round trip.
4. Files: only the allowed paths were changed.
5. Stops: none needed.
6. Looks: no UI in this job.

## Questions and suggestions

1. The brief asked for the toJson/tryFromJson/late-join tests in the existing `city_night_test.dart`, while the
   general rule asks for new tests in a new file. I followed the brief. A new test file (for example
   `city_night_late_join_test.dart`) would satisfy the general rule if the runner needs it.
2. `setAbsent` throws `ArgumentError` for an unknown id, while `moveToken` silently ignores one. Say if you want
   `setAbsent` to ignore it too.
3. `CityNightSave.save` and `clear` return `Future<void>`, unlike `NightSave`'s `void` plus `unawaited`. The tests need
   the await. Say if the night flow should follow `NightSave` instead.
4. `load` clears a corrupt or finished save with `unawaited(remove)`. The corrupt-save test passed when it read the key
   straight after `load`; that relies on the mock store updating at once. If it flakes, `load` needs an async form.

## Commit message — a draft

City night saved and restored: late join at the slowest position, absent tokens hold

Add CityNight.toJson and tryFromJson, which return null for any missing or wrong field and rebuild the
board, tokens, Bolts and gate. Add lateJoin, which seats a player on the first free start road at the
slowest present token's tile with 0 Bolts, and setAbsent and isAbsent, so an absent token holds through
moveToken. Add CityNightSave on the new prefs key party_city_night_v1, which clears a corrupt or finished
save on load. Tests cover the round trip, corrupt JSON, late join, a ninth player, absent tokens, and
save, load and clear on mock prefs.

## Status row

g3y done: City night saved and restored (toJson, tryFromJson, CityNightSave on party_city_night_v1), late join at the
slowest present position with 0 Bolts, absent tokens hold through moveToken; mine.sh 40 tests OK. Open: the hook into
PartyNight and the night flow (stop3a w2d), and the per-test check that the new tests fail on the old code.

## Delete

- none
