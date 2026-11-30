# flow4b f5 report: wave 3 review musts, tilesLeft rule, doc nits

## Summary
Brief: docs/briefs/m17/flow4b/f5.md. Only the seven allowed files changed; no layout, protocol, wire or snapshot change
(MatchSnapshot.version stays 2, maxCards stays 6).

- `stop_seat_column.dart`: `_stackPx` now takes five parameters (context, lines, style, widthPx and a new private
  `_Stack` value class that carries `gapPx` and `maxLines`). Its behavior is unchanged: the same gaps and the same
  line caps reach `_textPx`. The timer `Text` gets `maxLines: 1`, the same cap its height is measured with.
- `city_stop_panel.dart`: `_localPanel` passes `tilesLeft: night?.tilesLeft(id)`, the engine rule (the Plaza counts as
  a tile to build), in place of `roadLength - 1 - tilesBuilt`. The `dart:math` import went with the only `math.max`.
- `city_stop_gate_pick_test.dart`: the banner test runs inside `forEachLook` over the three frames, and it asserts the
  mounted headline's `maxLines == 1` (the first `Text` under the `gateBanner` key, whose data is `banner.headline`).
- `city_stop_local_shop_test.dart`: a new test, "with only the Plaza left to build, a short Build reads Need Bolts, not
  Road is finished". It builds 5 of 6 road tiles through `night.build`, then mounts the stop and checks the Build card.
- `shop_text.dart`: each of the five compact constants gets a `///` line; the doc example gets its missing space.
- `city_stop_view.dart`: the class doc says "35%" where it said "a third".
- `local_shop_panel_test.dart`: not changed. The brief allowed either test file; the rule test went in the rig file
  because it is the one that exercises the `city_stop_panel.dart` wiring.

Computed values, used in the new test (roadLength 6, buildCap 3, tileCost 3 from `CityRules` defaults in rules.dart):
- tiles built before the stop: 5 (`roadLength - 1`), so `tilesLeft('p1')` = 6 - 5 = 1 (the Plaza). The test asserts 1.
- bolts spent: 5 tiles x 3 = 15 (`builtTiles * tileCost`); saves run until the night holds at least 15, and the test
  asserts the bolts left are below `tileCost` (3).
- old panel value: `max(0, 6 - 1 - 5)` = 0, so the old code shows "Road is finished" and the new assertion fails on it.
  That is read from the formula, not run on the old code.
- new panel value: `tilesLeft` = 1, so the card reads `ShopText.needBolts(3, bolts left)`, "Need 3 Bolts, you have N".

Self-check (docs/review-rules.md part A):
1. Hosts: TV and PC host, phone "Play on this phone", phone "Show on this device", joined phone, one build older -
   not affected: the changes are the seat column and the local panel, which only the host phone's own shop uses
   (`city_stop_local_shop_test.dart`, `city_stop_gate_pick_test.dart`). Not traced past those files.
2. Kept state: nothing new is kept; `_Stack` is a const value. Nothing is going on: no change.
3. Combinations: the Build card with the pause menu, host away, player away, "Get ready", dropped link, results,
   leaving: the `tilesLeft` value is the only behavior change, and it is shown in the stop's local panel only.
   Covered by the new test and the existing `local_shop_panel_test.dart` cases (tilesLeft 0 and 3).
4. Folder and allow list: all seven touched files are in `allow:`. No other file was written.
5. Stop rather than overstep: nothing was stopped. The `StopSeat` import cycle and the other "should" findings are
   not in this brief and were left alone.
6. Every look: the banner test runs in `forEachLook` for all looks and the three frames. The new rig test uses
   `ShopText` and the default frame only; it does not check the look.

Checks:
- `tools/mine.sh`: first run FAILED (the new rig test: tiles left 0, because I built 6 tiles, not 5; fixed). Second run:
  `RESULT: ok: 6 file(s) formatted, 1 package(s) analyzed, 1 package(s) tested`, with `OK 94 tests packages/party_host`.
  The analyzer ran with `--fatal-infos` on packages/party_host and reported nothing.
- `dart format` and `dart analyze` ran inside mine.sh; no separate run.
- The banner test passed in the second mine.sh run; the rig test passed in the same run.

## Decisions
- The rule test is in `city_stop_local_shop_test.dart`, not `local_shop_panel_test.dart`: it covers the panel's wiring,
  which is the bug. A panel-only test with `tilesLeft: 1` would pass on the old code.
- The rig test's setup copies the first test's setup rather than extracting a helper, to keep the diff to the new test.
- `_stackPx` takes `_Stack` as a fifth positional parameter, with `gapPx` defaulting to `ToySizes.space8` as before.
- `city_stop_panel.dart`: the `dart:math` import is removed, since nothing else in the file used it.

## Blocked
Nothing blocked.

## Questions
1. The brief says the banner headline assertion "must fail without the compact change". I could not confirm this. Per
   wave3-review-report.md finding 2, the 900 px switch (`city_stop_panel.dart` / `gate_banner.dart` `maxLines`) predates
   this wave, so the headline `maxLines == 1` on the narrow left column probably passes on the old code too. Not run on
   the old code. Which change is the "compact change" the brief means? If none, the assertion proves the switch, not
   f3.
2. The rig test asserts the bolts left are under 3 without fixing the exact count, because `saveBonus` is not fixed in
   the test. If Claude wants an exact value, `rules.saveBonus` would give it.
3. Still open from the wave 3 review and not in this brief: the `StopSeat` import cycle (stop_seat_column.dart:8 and
   city_stop_view.dart:10), the 900 px switch's reachability, the duplicated plan build (stop_seat_column.dart:61, 140),
   and the 8-seat full-text case in `stop_view_test.dart`.

## Hand-over
- Files changed: the seven allowed files listed in Summary. `docs/briefs/m17/flow4b/f5-report.md` is new.
- Nothing staged, committed or deleted by this job.
- The new rig test passed in mine.sh; it was not run against the old code (see Questions 1).

## Commit message — a draft
flow4b f5: fix wave 3 review musts, tilesLeft rule, doc nits

StopSeat column: _stackPx takes five parameters, its gap and line cap in a
private _Stack value; the timer is one line, as it is measured. Local shop:
tilesLeft is the engine's (the Plaza counts as a tile to build), so a short
Build with only the Plaza left reads Need N Bolts, not Road is finished.
Banner test runs in every look and asserts the headline is one row. Doc
fixes in shop_text and city_stop_view. Layout, protocol and version unchanged.

Co-Authored-By: Claude Haiku 5.5 <noreply@anthropic.com>

## Status row
flow4b f5: done (_stackPx at five parameters, timer maxLines 1, tilesLeft from the engine with a rig test, banner test in every look, doc fixes); open: the banner assertion may pass on the old code (Question 1), StopSeat import cycle, duplicate plan build, 8-seat full-text test.

## Delete
- none
