# stop3a wave 2 review (w2i, w2c, w2d)

## Summary

Verdict: small fixes. Counts: must 0, should 6, could 7.
- **should** party_night.dart:96 — a Quick night's round is applied to a stale saved City night.
- **should** stop_view_test.dart:120 — the 12 dp floor is never exercised, so removing it still passes.
- **should** city_night_provider.dart:40 — the mid-night-joiner team-winner filter (a decision, not in the brief) has no test.

## Findings

- **should** packages/party_host/lib/src/night/party_night.dart:96 `recordRound` (and :109 `endNow`) call the City notifier for every night, Quick included; if the party save fails to load while the City save survives, a Quick night's round is applied to that old City night → in `start`, clear the City night when `settings.cityRush` is false (or check the City night belongs to this party night).
- **should** packages/party_host/test/city/stop_view_test.dart:120 the "at least 12 real dp" test passes without the floor in city_stop_view.dart:115, because the smallest frame text is body 22 px × 0.667 = 14.7 dp and button 28 px × 0.667 = 18.7 dp, so `max()` never engages → add a frame with a scale low enough that 22 px × scale is under 12 dp (for example 0.4) and assert the floor holds there.
- **should** packages/party_host/lib/src/night/city_night_provider.dart:40 the team-winner filter that drops a mid-night joiner from `teamWinners` has no test, though the report calls it the reason the code exists → add a test: a team round won by a player who joined after the start does not throw and pays only the night's players.
- **should** packages/party_host/lib/src/night/city_night_provider.dart:38 a round is a team round when no player has a `place` stat, so any solo game that omits `place` is paid as a team loss (everyone 1 Bolt) → confirm every placing game sends `place`, or pass the team flag explicitly.
- **should** packages/party_host/lib/src/city/city_snapshot.dart:12 `night.tokenOf(playerId)!` has no proof on the line before, which guideline §2 forbids → build the list with `for (final id in night.playerIds) if (night.tokenOf(id) case final token?) token`.
- **should** packages/party_host/test/city/stop_view_test.dart:148 the test named "a narrow body puts the seats under the map and a long list scrolls" asserts only the timer under the map and no exception; no scrolling is checked (the report admits this) → rename it, or add a 9+ seat case that asserts the last row can be reached.
- **could** packages/party_host/test/city/stop_view_test.dart:29 the doc for `_buildCount` says it is "The Bolts a Build costs"; it is the number of tiles built (the cost, 3 each, is not in this file) → reword the doc.
- **could** packages/party_host/lib/src/ui/city_stop_view.dart:156 the reveal price `tileCost * mine.builds` repeats `tileBuildCost` (city/rules.dart:186), so the two can drift → call `tileBuildCost`, or carry the Bolts in `StopReveal`.
- **could** packages/party_host/lib/src/night/city_night_provider.dart:29 `unawaited(_saveOnHost().save(night))` (also :45 and :51) has no error handling, so a failed prefs write is an uncaught async error; `NightSettingsNotifier` does the same → decide with the owner whether to log through `LogSink` (same as the existing pattern).
- **could** docs/briefs/m17/stop3a/w2i-report.md:11 says "19 cases ... plus the two snapshot cases", but city_night_build_test.dart has 19 tests in total (lines 24–198), 17 rule cases and 2 snapshot cases → correct the count.
- **could** packages/party_host/lib/src/city/city_night.dart:285 the doc of `tryFromJson` lists what makes it return null but omits the `built` check added in this job → add "or a built count outside 0 to the road length".
- **could** packages/party_host/test/city/city_night_provider_test.dart has no test for the `gamesPlayed >= nightGames` guard (city_night_provider.dart:37) or for `dropIfUnplayed` (party_night.dart:127); w2d's own report says the latter is untested → add one test each.
- **could** packages/party_host/lib/src/night/party_night.dart:83 `start` saves the party night before `CityNight.start` runs; if that throws (zero or duplicate player ids, city_night.dart:35), the party night runs with no City night → check whether the start card can pass zero players, and guard it if it can.

## Decisions to confirm

- w2d, city_night_provider.dart:38: team rounds are inferred from the absence of a `place` stat; confirm every placing game reports `place`.
- w2d, city_night_provider.dart:40-43: the winner filter for mid-night joiners is an addition the brief did not ask for, and it is untested.
- w2d, party_night.dart:81-84: a Quick start leaves a stale City save alone, which the brief asked for; the fix in the first finding changes that.
- w2d, city_night_provider.dart:29,45,51: saves are fire-and-forget, the same as `NightSettingsNotifier`.
- w2i, city_night.dart:109: `build` for an absent player returns silently (the brief asked for "does nothing"), so the Build stop cannot tell a player their build was refused.
- w2i, city_night.dart:244: a late joiner takes the fewest built tiles of the present players; confirm.
- w2i, city_night.dart:81: `playerIds` is a public getter the brief did not name (needed by `citySnapshot`).
- w2c, city_stop_view.dart:156-161: no `ShopText.stopRevealRow` was added (the brief allowed it "if needed"); the reveal text comes from the existing `ShopText` strings, and the price is computed in the view.
- w2c: `StopSeat` lives in city_stop_view.dart (the brief allowed a split into city_stop_seats.dart); the file is 166 lines.

## Could not check

- I did not run the tests or the analyzer (read-only job). Evidence used: run.log:54–56 (the runner recorded result 0 for w2i, w2c and w2d) and the workers' own reports; no test was re-run.
- Whether any game sends a solo round with no `place` stat (finding 4).
- Whether the start card can start a City night with zero players (finding 13).
- Whether `CityMapView` draws any text that the 12 dp test also counts (stop_view_test.dart:124).
- The look on a real device; the frames are only the test frames.

## Commit message — a draft

Review wave 2 of stop3a (w2i, w2c, w2d)

Read-only review of the three jobs against the guidelines, the review
rules and their briefs. Verdict: small fixes. Open: a Quick night can
apply a round to a stale City save (party_night.dart:96); the 12 dp
text floor is untested; the mid-night-joiner team filter is untested;
the team-round rule depends on every placing game sending `place`.
Nothing was changed outside this report.

## Status row

stop3a wave 2 review (w2i, w2c, w2d): verdict small fixes, 0 must, 6 should, 7 could; open: the six should findings (stale City save on Quick nights, untested 12 dp floor, untested team-winner filter, team-round inference, a `!` in city_snapshot.dart, a scroll test named for scrolling it does not do).

## Delete

- none
