# rw0 report: Roadworks contracts

## Summary

- Contracts only, no behaviour: `stopRoadworksId = 'roadworks'`, `StopReveal.roadCrew` (default false, in `==` and `hashCode`), `StopRounds.listsChoices` (default answers true for every seat).
- Tests were written in the two existing test files named in the allow list. I wrote them before the lib change, but did not run them before the lib change, so I did not see them fail on the old code. The final `tools/mine.sh` run is the only test run.
- `tools/mine.sh`: format, analyze and the touched tests pass: 60 tests in `packages/party_host`.
- Decisions:
  - `listsChoices` is a field (`final bool Function(String playerId)`), with the default `_allListChoices` as a private top-level function, so the constructor stays `const`.
  - `roadCrew` is placed after `openedGate` as a named param with default false, so every existing call site compiles unchanged.
  - The brief's `_allListChoices(String _)` uses the `_` wildcard parameter.
- The formatter collapsed the `StopRounds` constructor to one line (under 120 columns).

## Self-check (docs/review-rules.md part A)

1. Host setups: no UI in this job. Not applicable beyond the contracts.
2. Kept state: none added. `listsChoices` is a pure function, `roadCrew` a value on a reveal. Covered by `stop_cards_test.dart` (StopReveal group, roadCrew defaults false).
3. Combination with pause, away, Get ready, link drop, results, leaving: not applicable; no behaviour yet.
4. Stayed inside allow: yes, four lib/test files plus this report.
5. Stops: none needed.
6. Looks: no UI in this job.

## Tests added

`stop_cards_test.dart`:
- `roadCrew defaults to false`: `reveal.roadCrew` is false.
- `a reveal with the road crew is not equal to one without it`: `crew != plain`, and their hash codes differ.
- `two reveals that both have the road crew are equal and hash alike`.
- `the Roadworks card id is roadworks`: `stopRoadworksId == 'roadworks'`.

`stop_controller_test.dart` (group `StopRounds.listsChoices`):
- Built without `listsChoices`: answers `true` for ids `'a'`, `'zz'` and `''`.
- Built with `(id) => id == 'a'`: `'a'` gives true, `'b'` gives false.

## Hand-over

- Files changed:
  - `packages/party_host/lib/src/city/stop_cards.dart`: `stopRoadworksId` const; `StopReveal.roadCrew` named param, field, `==` and `hashCode`.
  - `packages/party_host/lib/src/city/stop_controller.dart`: `_allListChoices` default and `StopRounds.listsChoices` field and ctor param.
  - `packages/party_host/test/city/stop_cards_test.dart`: 4 new tests (above).
  - `packages/party_host/test/city/stop_controller_test.dart`: 2 new tests in a new group (above).
  - `docs/briefs/m17/stop3b/rw0-report.md`: this report.
- Checks: `tools/mine.sh` OK (8 files formatted, 1 package analyzed, 1 package tested, 60 tests).
- Not checked: no run of the new tests against the old code; no full workspace analyze (runner's job).

## Questions

1. G9 says new tests go in a NEW file, but the brief's allow list names only the two existing test files. I added to the existing files as the brief says. Should a new test file be allowed for the Roadworks tests?
2. The brief said "run them first". I wrote them first but ran them only after the lib change. Is that acceptable for a contracts job marked `tests-first: exempt`?

## Commit message — a draft

Add Roadworks contracts: id, StopReveal.roadCrew, listsChoices

Contracts only, no behaviour yet (rw1, w2g3 and rw2 add the card, the
banner and the UI). stopRoadworksId is 'roadworks'. StopReveal gets a
roadCrew flag, default false, in == and hashCode. StopRounds gets
listsChoices, a per-seat rule that defaults to true for every seat, so
an old app is offered no Roadworks once the wiring passes its own rule.

## Status row

rw0 done: Roadworks contracts (stopRoadworksId, StopReveal.roadCrew, StopRounds.listsChoices) with tests, mine.sh passing. Open: rw1 and the rest of the Roadworks card, banner and UI; the old-app rule is not yet wired by the night code.

## Delete

- none
