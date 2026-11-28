# citynight1 f3 report: spend guard, late-join price survives a restore

## Summary

Done. All five items of the brief are in; `tools/mine.sh` passes (53 tests in party_host, analyze clean).

- Item 4 (size, moved first): the JSON codec moved to the new `city_night_json.dart` as `tokenJson`, `gateJson`,
  `tokensFromJson`, `boltsFromJson`, `gateFromJson`, `gateKindNamed`, `stringList`. `city_night_test.dart` passed
  (38 tests) after this move, before items 1-3.
- Item 1: `spend` throws `ArgumentError` for an id with no token, before it touches the Bolts map.
- Item 2: `toJson` writes `startPlayers`; `tryFromJson` prices the rules with `forNight(players: startPlayers, kids:)`
  and returns null when `startPlayers` is missing or not an int. The constructor now takes `startPlayers` and builds
  `board` in its initializer, which keeps it at five parameters.
- Item 3: the over-120 `Token(...)` entry is wrapped.
- Sizes: `city_night.dart` 299 lines (gate 340), `city_night_json.dart` 90, `city_night_test.dart` 443 (gate 500).

Tests added (all in `test/city/city_night_test.dart`, the file the brief names):

- `spending for a player with no token throws ArgumentError and adds no Bolts entry`: `spend('ghost', 0)` throws;
  `toJson()['bolts']` is `{'p1': 0, 'p2': 0}`; the night still reads back (not null).
- `a late join keeps the tile price of the start, so the restored night prices as the live one`: 4 players start, `p5`
  joins. `tileCost` is 3 live and 3 restored. (`largeNightFrom` is 5, so 4 starts price at `tileCostSmallNight` 3;
  5 owners would price at `tileCostLargeNight` 2.)
- `a night with no start player count gives null` (startPlayers removed) and
  `a night whose start player count is not a whole number gives null` (startPlayers `'2'`).

Self-check (review-rules part A):

1. Host setups: this is the data model and codec only; no host UI. Covered by the round-trip tests above.
2. Kept state: `startPlayers` is set at `start` and kept by `toJson`/`tryFromJson`; the late-join test shows it is kept
   across a restore.
3. Combinations: no UI state combines here. `spend` and `lateJoin` keep their existing behaviour (the 38 existing tests pass).
4. Folder and allow: changed only the three allowed files plus this report.
5. Stops: none.
6. Looks: no UI change.

Not separately verified: I did not run the new tests against the old code to see them fail. Expected by reading: the
ghost spend (old code added a `ghost` Bolts entry and did not throw), the late-join price (old code priced 5 owners at 2),
and the two `startPlayers` tests (old code did not check the field).

## Decisions

- `allStarts` stays in `city_night.dart` (lateJoin uses it). It is passed to `tokensFromJson` and `gateFromJson` as
  `starts`, so the codec file holds no board geometry.
- `_gateFromJson` moved with the codec too. The brief did not name it; it is the gate half of the reader.
- Tests went into the existing `city_night_test.dart`, as the brief allows, although the worker rules say new tests go
  in a new file.
- The local `gateJson` in `tryFromJson` was renamed `gateEntry` so it does not shadow the imported `gateJson` function.

## Hand-over

Nothing is left in f3 except the questions below.

## Questions

1. Saves written before this change have no `startPlayers`, so `tryFromJson` now refuses them (returns null). Is a
   migration wanted (for example, read the start count from the owners), or is refusing them acceptable?
   `city_night_save.dart` was not touched.
2. `tryFromJson` does not check `startPlayers` against the owners (1 ≤ startPlayers ≤ owners.length would be the invariant,
   since a late join adds an owner). Suggest adding that check in a later job.

## Commit message — a draft

citynight1 f3: spend guard, late-join price kept across a restore

- spend throws ArgumentError for an id with no token, before touching the Bolts map.
- toJson writes startPlayers; tryFromJson prices the rules from it, not from the owner count,
  so a late join no longer reprices a restored night. A missing or non-int startPlayers gives null.
- The JSON codec moves to city_night_json.dart (city_night.dart 299 lines, gate 340).
- Wrap the over-120 Token entry.

## Status row

citynight1 f3 done: spend of an unknown id throws; startPlayers saved so a late join keeps the start price on restore; JSON codec split to city_night_json.dart. Open: nights saved before this change are refused on restore (no migration yet).

## Delete

- none
