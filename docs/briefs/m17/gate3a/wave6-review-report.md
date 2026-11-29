# Wave 6 review: gate3a rw (City night lastPlaces saved)

## Summary

small fixes
Counts: must 0 · should 1 · could 3
- **should** `city_night.dart:197`: the Roadworks card's build never clears `_lastPlaces`, so the offer stays and is now saved; the owner must decide whether it clears on use.
- **could** `city_night_json.dart:115`: a saved place has no upper bound (99 is accepted in a 2-player night).
- **could** `city_night_restore_test.dart:83`: the `roadworksFor` check compares restored with original only; it does not pin the true value for p2.

## Findings

- **should** packages/party_host/lib/src/city/city_night.dart:197 `_lastPlaces` is set only in `applyRound` and never cleared when the Roadworks card is used (`stop_controller.dart:272-273` calls `crewBuild`), so `roadworksFor` stays true and the save now keeps that offer across a restart → clear the used place in `crewBuild` with a test, or write the owner's decision that the offer survives.
- **could** packages/party_host/lib/src/city/city_night_json.dart:115 `lastPlacesFromJson` accepts any int of 1 or more, so a 2-player night can restore place 99 → also require `place <= owners.length`, with a test.
- **could** packages/party_host/test/city/city_night_restore_test.dart:83 the loop checks only that restored and original `roadworksFor` are equal, so both-false would pass; computed values here: p1 false, p2 true (2 players, kids false by default, no gate) → assert `roadworksFor('p2')` is true.
- **could** packages/party_host/lib/src/city/city_night_json.dart:1-3 the library doc lists what the file reads and writes (tokens, gate, Bolts) and omits built tiles and the new last-round places → add them to the list.

## Decisions to confirm

- Kept places are not cleared after a Roadworks build (`city_night.dart:197` is the only assignment): this is what makes the offer survive a restart, and the rw report asks the owner the same question (its Question 2).
- No upper bound on a saved place (`city_night_json.dart:115`): a hand-edited save is accepted; harmless for a local save, but not validated.
- An older build reading a new save: `tryFromJson` reads by key and ignores the extra `lastPlaces` key, so it loads; this is from reading the code, no test covers it.
- The existing provider test expectation was reversed ("a restored City night holds no lastPlaces" → keeps the places): follows the owner's rule, listed in the rw report.

## Could not check

- Tests-first evidence: `run.log` has no tests-first line for rw, so the rw report's "three failed on the old code" is not confirmed by the runner.
- Not run: `tools/mine.sh`, format, analyze and the test suite (read-only review); the "185 tests" claim is not re-checked.
- `city_night_save_test.dart` "clear forgets the saved night" and the provider test at line 257 were not read.
- Line counts: `city_night.dart` is 378 lines (checked, within the 380 limit).

## Commit message — a draft

Review: wave6 rw (City night lastPlaces saved)

Review report only; no code changed. Records the findings on the
rw job: one should (Roadworks places are not cleared after use, so the
saved offer survives a restart) and three could items, for Claude to
decide before any fix.

Co-Authored-By: Claude Haiku 5.5 <noreply@anthropic.com>

## Status row

M17 gate3a wave6 review of rw: no must findings; open: one should (Roadworks places kept after the card is used — owner to decide) and three could items.

## Delete

- none
