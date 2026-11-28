# k5b report: Kids preset reaches the City Rush rules

## Summary

- Added `cityNightFor(NightSettings settings, List<String> playerIds)` to the City night adapter. It throws `StateError` when `settings.cityRush` is off. Otherwise it returns `CityNight.start(playerIds:, kids: settings.isKids, decider: NightChampionDecider())`.
- The adapter now imports `night/night_settings.dart` and `city/city_night.dart`. Its library doc says the night's settings are imported too (the only City file that does).
- Four new tests in a `cityNightFor` group in the existing `night_adapter_test.dart`. No rules, board, city_night or night_settings file was touched.
- Test counts: `mine.sh` ran 18 tests in party_host, all passing.
- Before the change, `mine.sh` failed to compile the test file (`cityNightFor` undefined), so the new tests fail on the code as it was.
- Decisions:
  - Used the brief's `NightSettings.kids.copyWith(cityRush: true)` for the Kids City Rush case, which gives `isKids` true (length five is replaced by the Kids length of three before the comparison).
  - Used `const NightSettings(cityRush: true)` for normal City Rush.
  - The champion test moves Ann to tile 1 and leaves Ben on tile 0, so the real chain names only Ann. The stub decider would name both.
  - Kept the doc comment on `cityNightFor` to a why-line plus the throw.

## Test values computed

- Rules: `roadLength` 6 (`rules.dart:69`), `gateGame` 3 (`rules.dart:71`). A road has 6 entries with the Plaza last, index 5.
- Champion test: Ann at tile 1 has `plazaDistance` = 6 - 1 - 1 = 4. Ben at tile 0 has `plazaDistance` = 6 - 1 - 0 = 5. With no bolts, the chain's first step (Plaza distance) picks Ann alone, so `champions()` is `{'ann'}`.
- Kids City Rush: `rules.kidsPreset` true. `roadworksOffered(place: 4, lowestPlace: 4)` false (kids). `gateOffered(game: 3, gatesPlaced: 0)` false (kids).
- Normal City Rush: `kidsPreset` false. `roadworksOffered(place: 4, lowestPlace: 4)` true (lowest place above 1, and place equals lowest). `gateOffered(game: 3, gatesPlaced: 0)` true.
- Quick night (`const NightSettings()`): throws `StateError`.

## Self-check (docs/review-rules.md part A)

1. Every host setup: the adapter is a pure function of the settings and player ids; no host setup is changed. Covered by the existing adapter tests (unchanged) and the new `cityNightFor` tests.
2. Kept state: `cityNightFor` keeps no state. The night it returns is the one `CityNight` already keeps. Covered by the test `a Kids City Rush night...`, which reads `rules` only.
3. Combination with pause, away, Get ready, dropped link, results, leaving: not touched; the adapter is called by no screen yet (grep found no caller outside tests). Not applicable here.
4. Files: only `night_adapter.dart` and `night_adapter_test.dart`, plus this report.
5. Stopped: nothing to stop for.
6. Looks: no UI change. Not applicable.

## Hand-over

- Files changed: `packages/party_host/lib/src/city/night_adapter.dart` (new function, two imports, doc line); `packages/party_host/test/city/night_adapter_test.dart` (two imports, `cityNightFor` group with four tests).
- Checks: `tools/mine.sh` before the change: FAILED (compile error, expected). After the change: OK, 18 tests, 1 package analyzed, 2 files formatted.
- Not run: `dart analyze` standalone; `mine.sh` covers analyze for `packages/party_host`, and it reported no findings.

## Questions

1. Nothing calls `cityNightFor` yet (only tests). The night flow that should call it is outside this job; confirm that wiring is the next job.
2. `CityNight.start` with kids: the adapter passes `settings.isKids`. A Kids night with a non-City-Rush length never reaches here because of the throw. Confirm that is the intended rule.

## Suggestions

- The `NightSettings.isKids` doc describes the City Rush length handling in detail; it might belong in one place only. Not changed.

## Commit message — a draft

Subject: city: cityNightFor starts a City Rush night, Kids without Roadworks or gate

Adds cityNightFor to the City night adapter: it throws StateError for settings that are not City Rush, and otherwise starts a CityNight with kids set from NightSettings.isKids and the real champion chain. The four new tests cover Kids (no Roadworks offer, no gate), normal City Rush (both offered), a Quick night throwing, and the champion chain naming the player nearest the Plaza. The rules, board, city_night and night_settings files are unchanged.

## Status row

k5b done: cityNightFor (kids preset, City Rush only, real champion chain) with four tests; open: nothing in the night flow calls it yet.

## Delete

- none
