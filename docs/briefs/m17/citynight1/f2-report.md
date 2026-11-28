# f2 report: CityNightSave load takes a decider; restore reject tests; save doc wording

Status: done. `tools/mine.sh` passed (format, analyze, tests: 11 tests in packages/party_host).

## Files changed

- `packages/party_host/lib/src/city/city_night_save.dart`: `load` takes `{ChampionDecider decider = const StubChampionDecider()}` and passes it to `CityNight.tryFromJson`. The class doc now says the caller saves after each change and nothing here saves by itself. Added the `stubs.dart` import for the decider types.
- `packages/party_host/test/city/city_night_save_test.dart`: new test "the decider given to load names the champions of the loaded night", with a private `_FixedDecider` that always names `{'p2'}`. It saves a started two-player night, loads it with the fake, and expects `champions()` to be `{'p2'}`. The stub would give `{'p1', 'p2'}`, so the test tells the two apart. Before this change the test does not compile, because `load` had no `decider` parameter.
- `packages/party_host/test/city/city_night_restore_test.dart` (new): five tests on `CityNight.tryFromJson`, each starting from the `toJson()` of a started two-player night:
  - a started night restores from its own JSON: passes (positive control, not null).
  - two tokens on the same road do not restore: token 1's `roadId` is set to token 0's, which should hit `!roads.add(roadId)` in `_tokensFromJson`, so null.
  - a gate on a road that is not on the board does not restore: `roadId: 'not-a-road'`, which should hit `_allStarts(rules).contains(roadId)` in `_gateFromJson`, so null.
  - a gate past the end of its road does not restore: `tileIndex` = `forNight(players: 2).roadLength`, which should hit `tileIndex >= rules.roadLength`, so null.
  - a gate on the last tile of its road restores: `tileIndex` = `roadLength - 1`, not null. This pins the boundary.

## Checks

- `tools/mine.sh`: OK. 3 files formatted, 1 package analyzed, 1 package tested, 11 tests passed (6 in the save file, 5 in the restore file, by my count).
- `roadLength` for two players was not printed; it is computed in the test from `forNight(players: 2)`. `rules.dart:69` shows 6 for the standard rules, but I did not confirm that `forPlayers` leaves it at 6.

## Not verified

- The brief says each reject test must fail if its check is removed. I did not check this by removing the checks: the brief forbids editing `city_night.dart` in this job. The claim rests on reading the three checks named above, and the positive controls show that each test's mutation is the only cause of null.
- The brief's `tests-first: exempt` applies: the reject checks already exist on the base, so these tests pin existing behaviour and were not written first.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

city_night_save: load takes a ChampionDecider; pin restore rejects

load() passes its decider to CityNight.tryFromJson, so a restored night
names its champions with the decider the caller gives, not the stub.
The save doc now says the caller saves after each change.
New city_night_restore_test pins the reject checks: two tokens on one
road, a gate off the board, a gate past the road's end, and the last
tile restoring.

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

citynight1 f2: CityNightSave.load takes a decider and restore-reject tests are pinned (done). Open: the reject checks were not checked by removing them (city_night.dart is off-limits in this job).

## Delete

- none

## Questions

- The brief's title says "restore rejects pinned", but the do-list has no pinned check. I did not add one. Was a pinned-player check meant to be here?
- The brief lists `CityNightSave.save` under changes, but the do-list only asks for the class doc. I changed only the class doc; `save` is untouched. Is a change to `save` needed?
- Did `forPlayers` keep `roadLength` at 6 for two players? The test computes it, so it does not depend on the answer.
