# gate3a rw: the Roadworks lastPlaces survive a save — report

## Summary

- Done. `CityNight.toJson` now writes `'lastPlaces'`; `CityNight.tryFromJson` reads it back through a new `lastPlacesFromJson`.
- Tests first: the new restore cases were written and run before the code change. Three of them failed on the old code, as they should (the save had no key; the restore dropped the places). The two "still loads" guards passed on the old code, which is expected for guards.
- An old save without the key loads with empty `lastPlaces`. A bad entry is dropped alone; a bad save never refuses.
- `city_night.dart` is 378 lines (limit 380). No new dependency, no protocol or snapshot change, no stop-saving.
- `city_night_provider_test.dart` had a test that asserted the old behaviour ("a restored City night holds no lastPlaces"). It now asserts the places are kept. That is the one change to an existing expectation, and it follows from the owner's rule.
- `tools/mine.sh`: format, analyze and the touched tests pass (185 tests in party_host).

Files changed:
- `packages/party_host/lib/src/city/city_night_json.dart`: new `lastPlacesFromJson(Object? json, List<String> owners)`, keeping only owner ids with an int place of 1 or more.
- `packages/party_host/lib/src/city/city_night.dart`: `toJson` adds `'lastPlaces'`; `tryFromJson` sets `_lastPlaces` from it; the `lastPlaces` and `toJson` doc comments and the `tryFromJson` doc now say the places are saved and that bad ones are left out.
- `packages/party_host/test/city/city_night_restore_test.dart`: new group "CityNight keeps its last-round places through a save" (4 tests), a `_jsonWithPlaces` helper, and a `stubs.dart` import.
- `packages/party_host/test/city/city_night_provider_test.dart`: renamed and re-asserted the restored-night test (see Summary).

Decisions:
- The decode helper goes in `city_night_json.dart`, beside `boltsFromJson`, as the brief says.
- A place of 0, a negative place, a double or a string is "bad" and dropped, because the brief's rule is "an int of 1 or more".
- `lastPlacesFromJson` takes any non-map (including null) as "no places", so a missing key needs no special case in `tryFromJson`.
- `city_night_save_test.dart`, `city_night_test.dart` and the other allow-listed files were not changed: nothing in them needed a change.

## Self-check (review-rules part A)

1. Host setups: the save is the same for a TV or PC host and a phone host, since it is the `CityNight` data only. Test: "the places of the last round are saved and restore as they were" (restore test).
2. Kept state starts and ends: starts at `applyRound`, ends with the night. Saved on each save, restored on load, cleared with the night (`clear`, save test "clear forgets the saved night", unchanged and still passing). A night with no round has no places (provider test "lastPlaces holds the places of the last round…", line 257, expects empty before the first round). Not separately tested after a restore.
3. Combination with pause, away, "Get ready", dropped link, results, leaving: no UI or flow code is touched. The only new behaviour is that `roadworksFor` after a restart now sees the saved places. Tests: "the places of the last round are saved and restore as they were" compares `roadworksFor` for every player. Not covered: the stop flow after a restart; see the questions.
4. Stayed in allow: yes, all six files named in `allow:`, and the report file.
5. Stopped rather than overstep: nothing stopped; no file outside `allow:` was needed.
6. Looks: no UI change, so no look or TV size applies.

## Test values computed

- Two players, `StubRoundPlacing` (places in slot order): `lastPlaces` = `{'p1': 1, 'p2': 2}`, both before and after the restore.
- Three players, the provider test: `{'p1': 1, 'p2': 2, 'p3': 3}` after the round, and kept after the restart.
- Bad-entry case `{'p1': 'first', 'p2': 2, 'ghost': 1}` restores as `{'p2': 2}`; `{'p1': 0, 'p2': 2}` restores as `{'p2': 2}`.
- A list `['p1', 'p2']` restores with `{}`; a removed key restores with `{}`.
- `roadworksFor` values: not asserted. The restore test checks that the restored value equals the original value for each player; the actual true/false values were not computed in this job.

## Hand-over

`tools/mine.sh` output at the end: `OK 185 tests packages/party_host` and `RESULT: ok`. `tools/check.sh` was not run by me, as the brief says.

## Questions

1. Should the restore test pin the `roadworksFor` values (true for the last place when a tile is left and offered), not only that they match? I did not compute them here.
2. After a restart in the middle of a stop, the Roadworks card may be offered again if the save falls between the round and the card being taken. Is that right, or should the places clear once the stop is done? This job does not change it.
3. Should the saved places carry a version or the round number, so an old app build reading a new save knows the field exists? The brief said no protocol change, so I did not add one.

## Suggestions

- Add a `roadworksFor` value test in the restore file once question 1 has an answer.
- `city_night.dart` is at 378 of 380 lines: the next change to it needs a split first.

## Commit message — a draft

City night: save the last-round places in toJson and tryFromJson

Roadworks is offered to the last place of the last round, but the places were
not saved, so a restart lost the offer. CityNight.toJson now writes
'lastPlaces', and tryFromJson reads it back through lastPlacesFromJson, which
keeps only player ids with a place of 1 or more and drops anything else.

An old save without the key loads with no places, and a bad entry never
refuses the save. The provider test that asserted the old behaviour now
asserts the places are kept. Tests first: the new restore cases failed on
the old code.

## Status row

M17 Roadworks: last-round places are saved with the City night, so the offer survives a restart; old saves load with none. Open: the roadworks values are not pinned by a test, and the stop flow after a restart is not checked.

## Delete

- none
