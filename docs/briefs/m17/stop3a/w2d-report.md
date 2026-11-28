# stop3a w2d report: CityNight follows the party night

## Summary

- A City Rush night now starts, records each game's placing (or team result), saves after each change, and is cleared when the party night ends.
- A Quick night is unchanged: the City provider is only started for `settings.cityRush`, and the City provider stays null.
- `tools/mine.sh`: format, analyze and the touched tests all pass (86 tests in party_host, including the new City file).
- No protocol, wire, UI or flow change.

## Files changed

- `packages/party_host/lib/src/night/city_night_provider.dart` (new): `cityNightProvider` (`NotifierProvider<CityNightNotifier, CityNight?>`) and `CityNightNotifier` with `build` (loads the save with `NightChampionDecider`, reads only `prefsProvider`), `start(settings, playerIds)`, `recordRound(RoundResult)`, `clear()`.
- `packages/party_host/lib/src/night/party_night.dart`: `start` starts the City night when `settings.cityRush`, with the ids of the players joined now; `recordRound` and `endNow` pass the round to the City night; `_set(null)` clears it. Imports added for `city_night_provider.dart` and `night_settings.dart`.
- `packages/party_host/test/city/city_night_provider_test.dart` (new): 11 tests (below).
- `docs/briefs/m17/stop3a/w2d-report.md` (new): this file.
- `packages/party_host/test/party_night_test.dart`: not changed (existing tests pass unchanged).

## Tests and computed values

Checks run: `tools/mine.sh`, twice (first run: 3 analyzer infos, all fixed: an unnecessary import and two missing `const`s; second run clean).
Result: `ok: 7 file(s) formatted, 1 package(s) analyzed, 1 package(s) tested`, and `OK 86 tests packages/party_host`.

Expected values, each computed from the rule tables in `rules.dart`:

- Quick night: `cityNightProvider` is null after a Quick start.
- City Rush start with p1, p2, p3: `playerIds` = `[p1, p2, p3]`, `gamesPlayed` = 0.
- Kids City Rush (`NightSettings.kids.copyWith(cityRush: true)`, `isKids` true): `placementBolts` equal `forNight(players: 3, kids: true).placementBolts`.
- One round, places 1, 2, 3: bolts `[5, 3, 2]` (`rules.placementBolts` starts `5, 3, 2, 1`), `gamesPlayed` 1, and the saved night loads with p1 at 5.
- `endNow` with places 1, 2, 3: `gamesPlayed` 1, bolts `[5, 3, 2]`.
- Team game, 4 players, winners {p1, p2}, no `place` stat: after 4 games `[12, 12, 4, 4]` (3 and 1 per game); after game 5 (last, doubled) `[18, 18, 6, 6]`.
- Team loss, winners empty, 4 players, 5 games: every player `[6, 6, 6, 6]` (1 per game, 2 in the last game).
- `end()` on the party night: `cityNightProvider` null and `CityNightSave.load()` null.
- A new container on the same prefs after one round: `gamesPlayed` 1, p1 bolts 5.

## Self-check (review-rules part A)

1. Host setups: no UI change; the City night is built by the party night's `start`, which every host path calls. Covered by the provider tests only; no widget test on a TV, PC or phone host.
2. Kept state: starts in `PartyNight.start` when City Rush, ends in `_set(null)` (via `end()`). Test: "ending the party night clears the saved City night". `dropIfUnplayed` also goes through `_set(null)`, which clears the City night, but no test covers that path.
3. Combinations with the pause menu, host away, player away, "Get ready", dropped link, results and leaving: not covered. The City night is not touched by those flows; no test shows it.
4. Stayed inside the allow list: yes.
5. Stop: none needed.
6. Looks: no UI change, so no look or size test applies.

## Decisions

- Team winners are filtered to the night's own player ids before `applyRound`. `applyRound` throws `ArgumentError` for a winner outside the night, and a player who joined after the start has no place in it. Without the filter a mid-night joiner who wins a team round would crash the game's result.
- The save is fire-and-forget (`unawaited`), the same as `NightSettingsNotifier.update`. `FakePrefs.setString` applies its write synchronously, so the tests read the saved value without awaiting.
- `recordRound` checks `gamesPlayed >= nightGames` before calling `applyRound`, instead of catching the `StateError`. A finished night is left as it is.
- After the last game the in-memory night stays over until the party night ends. A later load clears a finished save (existing `CityNightSave.load` behaviour).

## Hand-over

Questions:
1. A Quick night reads `cityNightProvider` in `recordRound`, which loads the saved City night. If a City save is left while the party night is not (a failed party save, say), a Quick night's round would be applied to that old City night. The brief does not cover this; a fix would clear the City night on a Quick start. I did not add it, since the brief says a Quick night behaves exactly as before.
2. Should the `dropIfUnplayed` path get its own test? It goes through `_set(null)`, so it clears the City night, but nothing checks that.
3. The team-winner filter (decision above) is my addition; confirm it is wanted.

Suggestions:
- A widget or integration test on the City Rush start card (start, play, end) would show the flow end to end. Not in this job.

## Commit message — a draft

Start the City Rush night with the party night

A City Rush night now starts with the party night, records each game's
placing or team result, and saves after each change. The party night clears
it at its end, and a restarted host resumes it. Quick nights are unchanged.
The new cityNightProvider is in night/ and reads only prefs, so the two
providers do not depend on each other in a loop.

## Status row

w2d: City Rush night follows the party night (start, each game's placing or team result, save, clear at end, resume on restart); tested in `city_night_provider_test.dart`. Open: no widget or integration test of the City start card; a Quick start does not clear a stale City save; `dropIfUnplayed` path untested.

## Delete

- none
