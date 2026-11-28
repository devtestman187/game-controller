# w2b report: phone shop cards and labels (Build count, Save +2, "Open gate")

## Summary

- Added the pure function `stopCards` (Build and Save cards for one stop), the `StopReveal` value type, and the ids `stopBuildId` / `stopSaveId`.
- Added `ShopText.openGate` ("Open gate") and `ShopText.openGateDetail` ("One Build, no tile"). Every existing constant is kept.
- Wrote the tests first in a new file, `test/city/stop_cards_test.dart`, covering every case the brief lists plus StopReveal equality.
- No CityNight change, no controller, no widget. `ChoiceMessage.maxCards` is not touched.
- `tools/mine.sh` ran once and passed: format, analyze, and the touched tests (party_host: 199 tests OK). The output line was `OK 199 tests packages/party_host`, `RESULT: ok`.
- Computed test values (the expectations, all from the rule inputs `tileCost` 3, `buildCap` 3):
  - 6 Bolts, 5 tiles left, not gated: affordable = 6 ~/ 3 = 2; min(2, 3, 5) = 2, so Build maxCount 2, enabled, cost 3.
  - 20 Bolts, 5 tiles left: affordable 6; min(6, 3, 5) = 3, so maxCount 3.
  - 20 Bolts, 2 tiles left: min(6, 3, 2) = 2, so maxCount 2.
  - 2 Bolts: affordable 0; min is 0, so Build is disabled and sent with maxCount 1; Save enabled.
  - Gated, 3 Bolts: Build title "Open gate", detail "One Build, no tile", maxCount 1, cost 3, enabled (3 >= 3).
  - Gated, 2 Bolts: Build disabled (2 < 3), Save still enabled.
  - Titles: "Build" 5, "Save +2" 7, "Open gate" 9 code points, all within 24.

## Self-check (review-rules part A)

1. Host setups: n/a. The job is pure functions and strings with no host UI; no setup is touched.
2. Kept state: none. The functions hold no state; `StopReveal` is an immutable value.
3. Combination with the pause menu, host away, player away, "Get ready", dropped link, results, leaving: n/a. Nothing here is wired into a flow yet; the caller (a later wave) owns that.
4. Stayed in the job's folder and inside `allow:`: yes. Four files only (see below).
5. Stop rather than overstep: nothing needed a stop. The design choices are listed under Decisions.
6. Every look: n/a. No widget or layout is changed. The only visible strings are the three labels, each checked for the 24-code-point limit in the test "every title is 24 code points or fewer".

## Decisions

- With no tile left (`tilesLeft` 0) and the next tile free, Build is disabled and sent with maxCount 1. The wire needs at least 1, and the brief did not name this case. Why: it keeps the card valid and greyed out.
- The gated Build card costs `tileCost` (3), not 0, and is enabled with `bolts >= tileCost`. Why: the brief says one Build's Bolts pay the gate.
- The gated Build card carries `ShopText.openGateDetail` as its detail line. Why: the brief gives the detail string, and it reads as the explanation of the gate.
- Save is always present and always enabled, with maxCount 1 and id "save". Why: the brief says Save is present and enabled in every case.
- `StopReveal.builds` is 0 when `saved` or `openedGate` is true. This is a dartdoc contract only; no assert was added. Why: the brief named the rule in the doc, not as a runtime check.

## Files changed

- `packages/party_host/lib/src/city/stop_cards.dart` (new): `stopBuildId`, `stopSaveId`, `stopCards`, the two private card builders, and `final class StopReveal`. Imports only `protocol` and `shop_text`.
- `packages/party_host/lib/src/text/shop_text.dart`: added `openGate` and `openGateDetail`; existing constants kept.
- `packages/party_host/test/city/stop_cards_test.dart` (new): the tests, written first. Formatting was applied by `mine.sh`.
- `docs/briefs/m17/stop3a/w2b-report.md` (new): this report.

## Hand-over

- The new lib file is about 110 lines, well under the 300-line target. `shop_text.dart` was about 35 lines before this job and is well under 380.
- `shop_demo_screen.dart` still has its own private `_buildCost` / `_buildMaxCount` constants and does not call `stopCards`. Wiring the demo or the stop flow to `stopCards` is for a later wave, not this job.
- The `ChoiceCard.maxCount` for a gated Build is always 1, so the phone never offers a stacked "Open gate".

## Questions

1. Should a Build with no tile left (`tilesLeft` 0) be disabled as here, or should the caller not offer Build at all? The brief did not say.
2. Should `StopReveal.playerId` be a `String`? The brief did not give a type; `String` was assumed to match the other player ids.
3. Should the gated Build's "enabled" threshold use `tileCost` (3 Bolts) or a separate gate price? The brief reads as the same price.

## Suggestions

- If a later wave wants the gate price to differ from a Build, add a named `gateCost` argument rather than reusing `tileCost`.

## Commit message

```
stop3a w2b: phone shop cards for a stop

Add stopCards, the Build and Save cards one stop offers, as pure functions,
plus the StopReveal value type and the stop card ids. Build counts the
Bolts, the cap and the tiles left (up to 3 a stop); when the next tile is
gated, Build reads "Open gate" and is one pick that pays the gate with one
Build's Bolts. A Build that cannot be paid for is greyed out with maxCount 1.
Add the Open gate labels to ShopText. Tests first, in a new file.
```

## Status row

- stop3a w2b: done: `stopCards` (Build count, Save +2, Open gate when gated), `StopReveal`, and the shop labels, with tests (party_host passes). Open: wiring the cards into the demo and the stop flow (a later wave), and the questions above on the empty-tile case and the gate price.

## Delete

- none
