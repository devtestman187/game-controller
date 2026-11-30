# flow4a wave2 review: e3, e4, f1

## Summary

Verdict: **small fixes**.
Counts: 2 must, 4 should, 3 could.
Most important:
- `city_stop_panel.dart:92` gives the gate banner's dot the number's colour, not the player's chosen character colour (`toy_badge.dart:61`), so the dot disagrees with every other screen for a player who picked a character.
- `city_stop_no_stop_test.dart:78` (via `:44`) runs the "every seat away" test with the rounds null too, so `city_stop_provider.dart:116` short-circuits on the first operand and the away check is never reached; the three f1 tests also stay unproven against the lib (f1 skipped the commitStop mutation).
- `city_stop_panel.dart:99` floats the banner over the body's top centre, where `city_stop_view.dart:176` draws the countdown, so it can cover the timer while the pick is open; e4's report says unchecked.

Mechanical `tools/review.sh --base 01052e6d`: 0 fail, 3 size notes.

## Findings

- **must** packages/party_host/lib/src/ui/city_stop_panel.dart:92 the picker's dot is `Color(players[picker]?.color ?? 0)`, and `GamePlayer.color` is `playerColor(number)` (connection/lib/src/game_types.dart:56), which misses the host-given character that `ToyBadge` draws (`toy_badge.dart:61` `character?.colourIn(colors) ?? colors.player(number)`), so a player who chose a character shows another player's colour in the banner. → Build the colour with `ToyCharacter.of(p.character, p.number).colourIn(look.colors)` (pass the look colours into `_banner`).
- **must** packages/party_host/test/city/city_stop_no_stop_test.dart:63 the three tests are only meaningful by inspection: the brief's proof ("the test must still fail when the commitStop lines are removed") was skipped (f1-report.md Hand-over) and run-findings.md records "passes on the old code". → Have someone with `city_stop_provider.dart` in allow delete lines 118-119 once, run this file, see tests 1 and 2 fail on `stopCommitted`, and restore; or accept the exemption in writing.
- **should** packages/party_host/test/city/city_stop_no_stop_test.dart:78 the "every seat away" test mounts through `_nightWithGames`, whose `cityStopRoundsProvider.overrideWithValue(null)` (:44) makes `rounds == null` true first, so `city_stop_provider.dart:116` never evaluates `seatIds.every(night.isAbsent)` and removing the away check would not fail this test. → Give the away test a stub rounds provider (as city_stop_mount_test's rig does) so the away operand is the one that fires, or drop "every seat away" from its name.
- **should** packages/party_host/lib/src/ui/city_stop_panel.dart:99 the banner is a `Positioned` at `top: ToySizes.space8` over `CityStopView`, whose top holds the countdown (`city_stop_view.dart:176`, key `stopTimer`) and the first seat rows, so it can hide the timer during the pick. → Confirm with Claude where the banner sits relative to the timer (the view cannot be edited from e4's allow); add a test or frame check once decided.
- **should** packages/party_host/lib/src/ui/gate_banner.dart:34 `Border.all(color: colors.ink)` leaves the default 1 px edge, while every other toy surface draws `look.sizes.outlineWidth` (3 in the menu look, 4 in TV: `night_widgets.dart:101`, `local_shop_panel.dart:124`), so the banner looks thinner than the panel beside it. → Pass `width: ToyLookScope.of(context).sizes.outlineWidth`.
- **should** docs/briefs/m17/flow4a/e3-report.md:1 neither this report nor docs/briefs/m17/flow4a/e4-report.md:1 opens with `## Summary` or ends with `## Hand-over` (docs/briefs/templates/COMMON.md:6), and e3's has no self-check at all while e4's skips item 5 (COMMON.md:7, review-rules A). → Add the Summary, Hand-over and all six self-check lines to e3's report and item 5 to e4's.
- **could** packages/party_host/lib/src/ui/last_round_beat.dart:41 the chip text `'x2'` is a literal in the widget because `night_text.dart` was outside e3's allow (`last_round_beat_test.dart:154` repeats it). → Move it to `NightText` (next to `lastRoundBanner`, night_text.dart:48) in a later job.
- **could** packages/party_host/lib/src/ui/gate_banner.dart:7 the dot is `_dotSizePx = 20.0` frame px in both looks, while the panel's text has a dp floor (`local_shop_card.dart:23`, `localShopMinTextDp / scale`), so the dot shrinks with the TV scale on a phone-sized frame. → Size it from the look or with the same dp floor.
- **could** packages/party_host/lib/src/ui/night_scoreboard_screen.dart:149 the beat only absorbs pointers, so the frame's Escape shortcut (and Enter on any focused footer button) still acts under it, which is short of "no old button under it works" (e3-report.md question 1). → Have the beat take focus/block the shortcut while `lastRoundBeat` is non-null.

## Decisions to confirm

- e3 put the briefed Back-to-games footer test in `last_round_beat_test.dart:193` instead of `night_scoreboard_card_test.dart` (new-tests-in-new-file rule over the brief's named file); it passes on the old code and is a regression guard only (e3-report.md note 3).
- e4's why line passes `controller.roundNumber` as the game number (`city_stop_panel.dart:91`); that is right only because `gatePickDue` pins the pick to `rules.gateGame` (`rules.dart:228`), and the test asserts it that way.
- e4 made `LocalShopPanel.title` default to `ShopText.yourShop` (`local_shop_panel.dart:17`) so `stop_view_test.dart:85` and `stop_view_thumby_test.dart:56`, both outside allow, still compile.
- e3 made the beat's key a constructor default (`last_round_beat.dart:11`), as `player_badge_ring.dart:18` does, so a caller cannot pass another key.
- f1's `(unless keepOver)` at `night_save.dart:25` is still loose: an over night that ended early is cleared even with `keepOver` (`night_save.dart:34`); the next sentence gives the full condition.

## Could not check

- The suite counts (e3 "154 tests", f1 "291 tests") and the 19:24 full check: not rerun here; only the runner's `run.log` and the 0-fail `tools/review.sh` run.
- Whether the banner actually covers the timer, and whether anything stays focused under the beat: no device or frame run.
- What the 19:06 `tools/review.sh` FAIL list held beyond the `build()` length that was hand-fixed; its log (`run-review.log`) is gone.

## Commit message — a draft

flow4a wave2 review: report on e3, e4 and f1

Nine findings: the gate banner's dot uses the number's colour instead of the
player's character, the away case of the last-stop test never reaches the away
check, the banner can cover the stop's countdown, and the f1 tests are unproven
against the lib. Also the banner's border width, the missing report sections,
the x2 literal and the dot size. No code changed.

## Status row

flow4a wave2 review: done (e3, e4, f1 each reviewed against its brief, the guidelines and review-rules A/B; 2 must, 4 should, 3 could); open: the two musts (dot colour, commitStop proof) and the away-test rewrite.

## Delete

- none
