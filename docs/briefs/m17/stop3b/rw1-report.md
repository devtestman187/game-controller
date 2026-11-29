# rw1 report: Roadworks card and effect (stop3b)

STATUS: stopped. The behaviour is built and the checks pass, but `city_night.dart` is now 408 lines, over the 400-line hard limit (G3), and the allow-list gives no file to split it into. See question 1.

## Files changed

- `packages/party_host/lib/src/city/city_night.dart`: adds `roadworksFor(String id)` (the last place of `lastPlaces`, present, a tile left, and `roadworksOffered` with the largest place as `lowestPlace`) and `crewBuild(String id)` (lays the next tile for free, same token move as `build`; throws `StateError` when the road is complete or the next tile is gated). File is 408 lines (was 378).
- `packages/party_host/lib/src/city/stop_cards.dart`: `stopCards` gets `bool roadworks = false`; when true, adds `ChoiceCard(id: stopRoadworksId, title: ShopText.roadworks, detail: ShopText.roadworksDetail)` as the third card (no cost). It is now 6 parameters (see question 2).
- `packages/party_host/lib/src/city/stop_controller.dart`: `_cardsFor` passes `roadworks: rounds.listsChoices(id) && night.roadworksFor(id)`; `_apply` handles `stopRoadworksId` when `roadworksFor` still holds (`crewBuild`, `StopReveal(builds: 1, roadCrew: true)`), else falls through to Save. A local `isAway` replaces the repeated `night.isAbsent(id)`.
- `packages/party_host/lib/src/text/shop_text.dart`: `roadworksDetail = 'Road crew builds your next tile, free'`, `roadCrewBanner(name) = 'Road crew! $name built a tile'`.
- `packages/party_host/test/city/stop_cards_test.dart`: group for the Roadworks card (offered: 3 cards, third is Roadworks, cost null, enabled; default: 2 cards).
- `packages/party_host/test/city/city_night_build_test.dart`: group "roadworks and the road crew" (crewBuild, roadworksFor cases).
- `packages/party_host/test/city/stop_controller_test.dart`: `_rig` takes `listsChoices` (default all true); group "Roadworks at a stop" (offer to last place only, unlisted seat not offered, pick builds free with roadCrew reveal, withdrawn offer falls back to Save).
- `packages/party_host/test/city/stop_kids_test.dart` (new): Kids night never offers Roadworks at any stop for any seat, and places no gate; the same night without kids does offer it to the last place.
- `docs/briefs/m17/stop3b/rw1-report.md` (this file).

## Tests first

Before the code change, `tools/mine.sh` failed: compile errors for `crewBuild`, `roadworks:`, `roadworksDetail`, and the new stop test failed on the missing offer. After the change: `tools/mine.sh` OK, 158 tests passed in packages/party_host, format and analyze clean.

Values the expectations rest on:
- 4-seat night (a, b, c, d), stub placing in seat order: `lastPlaces` {a:1, b:2, c:3, d:4}; `roadworksFor('d')` true, c and a false.
- `teamWinners` {a, b}: `lastPlaces` {a:1, b:1, c:2, d:2}; c and d true, a and b false.
- `teamDraw`: all places 1; everyone false.
- `crewBuild` twice on a: bolts 0, `tilesBuilt` 2, `tilePosition` 1.
- Six `crewBuild`s on d: `tilesLeft` 0, `roadworksFor('d')` false.
- Stop pick Roadworks by d: reveal `StopReveal(d, builds 1, saved false, byDefault false, roadCrew true)`, d's bolts unchanged, `tilesBuilt` 1.
- Kids night, games 1 to 5: `lastPlaces['d']` 4 each game; no Roadworks in any stop's cards; `board.gate` null.

Note on the fallback test: `ChoiceRound.pick` already rejects a card not in `cardsFor` at pick time, so a pick by an unoffered player never reaches `_apply` (it becomes a default outcome). The fallback is reachable only when the offer is withdrawn between pick and close, so the test places a gate after the pick.

## Self-check (R part A)

1. Hosts: stop tests use the TV-style host (`HostServer`, no phones); the old-phone case is `listsChoices` false (test "a seat whose phone does not list the choices"). A phone on "Play on this phone" or a joined phone is not separately tested here (covered by the existing round tests).
2. Kept state: `roadworksFor` reads `lastPlaces`, which is empty until a round is applied and after a restore (not saved), so it is false with nothing going on (test "false with no round applied").
3. Combinations: gated next tile, complete road, absent last place, Kids night, tied first, and withdrawn offer are each tested. The pause menu, host away, "Get ready", dropped link and results are not exercised by these tests.
4. Only allow-listed files changed (plus this report). Other lib files were read, not edited.
5. Stopped at the size rule (question 1) rather than work around it.
6. Look: no UI change in this job; the TV banner is job rw2.

## Commit message — a draft

Roadworks card for the last place: the road crew builds the next tile

Adds the Roadworks shop card (stop3b). CityNight.roadworksFor offers it to the last place of the last round
(ties all) when the rules allow, the player is present, a tile is left and the next tile is not gated.
CityNight.crewBuild lays that tile for free. StopController offers the card to seats whose phones list the
choices, and on a pick applies crewBuild and reveals roadCrew with builds 1. Kids nights never offer it.

## Status row

rw1 done: Roadworks offer (last place, ties all; not Kids, gated or complete road), free crew build, stop reveal and shop text, with tests; open: `city_night.dart` is 408 lines (over the 400 limit), and `stopCards` has 6 parameters, both awaiting a decision (rw2 banner and rw1 size fix).

## Delete

- none

## Questions

1. `city_night.dart` is 408 lines after this change (378 before), over the 400 hard limit. The fix is to move `roadworksFor`/`crewBuild` (or the private board helpers at the bottom of the file) into a new lib file, which the allow-list does not permit. Please allow a new file, e.g. `packages/party_host/lib/src/city/city_night_roadworks.dart`, or say how to proceed.
2. `stopCards` now takes 6 named parameters, over the 5-parameter rule. The brief names the `roadworks` parameter, so I kept it. A value object (e.g. a `StopCardsInput` holding bolts, cost, cap, tiles left, gated, roadworks) would fix it, but changes the signature. Decision needed.
3. `stop_kids_test.dart` never places a gate, so its "places no gate" assertion is trivially true. A meaningful check needs the real gate game, which lives in the night wiring, not in CityNight. Suggest a follow-up test at the provider level.
4. I read "the player present" in the brief as: in `lastPlaces` and not absent. Tell me if it should mean something else.
5. The `_apply` refactor (`isAway` local) is a small change beyond the brief; easy to revert if unwanted.
