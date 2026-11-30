# flow4afix wave1 review (g1, g2, g3): report

## Summary

small fixes
Counts: must 1 · should 5 · could 4
1. The no-character dot test (gate_banner_dot_test.dart:90) passes on the old code, which the g1 report admits.
2. The picker-missing-from-roster branch (city_stop_panel.dart:109) is a brief requirement with no test.
3. The dot size changed with no test of its size, and only one screen size is tested (gate_banner_dot_test.dart:42).

## Findings

- **must** packages/party_host/test/gate_banner_dot_test.dart:90 The no-character test passes on the old code (g1-report.md:13-14 says so; `Color(players[picker]?.color ?? 0)` already paints the palette color for a picker with no character) → make the test fail on the old code, e.g. a picker missing from the roster (old: `Color(0)`, new: `colors.player(0)`), or say in the report that it is a regression pin.
- **should** packages/party_host/lib/src/ui/city_stop_panel.dart:109 The roster-missing branch (number 0, palette fallback, brief item 1) has no test → add a test where the roster lacks the picker, in every look.
- **should** packages/party_host/test/gate_banner_dot_test.dart:42 Every test mounts at 1280x800 only, and nothing asserts the dot's size, though the dot's size now depends on the text scale → mount the size test at a second size (e.g. a phone) and assert the dot width equals the headline's font size.
- **should** packages/party_host/lib/src/ui/gate_banner.dart:29 `dotSize` (also :47) drops the unit that `_dotSizePx` had (guidelines §4 units in names; the value is logical px) → rename to `dotSizePx`.
- **should** packages/party_host/test/gate_banner_dot_test.dart:27 `_idle(Duration after, ...)` never uses `after` (guidelines §2 unused parameters) → drop the parameter, or use `_` if the signature must stay.
- **should** packages/party_host/test/gate_banner_dot_test.dart:70 `unawaited(... run(...))` is never awaited, so the stop is still pending at teardown (guidelines §9 await every async side effect) → keep the future and await it (or cancel the stop and await that) in the helper's teardown.
- **could** packages/party_host/lib/src/ui/gate_banner.dart:29 `?? 0` is a dead fallback: `localShopStyle` always sets `fontSize` (local_shop_card.dart:25), and if it were null the dot would vanish silently → read the floored size from one helper that returns a double, not from the style.
- **could** packages/party_host/test/city/city_stop_no_stop_test.dart:88 `expect(container.read(cityStopRoundsProvider), isNotNull)` checks the test's own override, not the behaviour; the throwing stub (:40-43) is the real check → keep it if the brief's item 3 must stay, and say in a comment that the stub is the proof.
- **could** packages/party_host/test/city/city_stop_no_stop_test.dart:42 `roundFor: (present, setup, timing) => throw ...` has three unused parameters (guidelines §2) → use wildcard parameters.
- **could** packages/party_host/test/gate_banner_dot_test.dart:84 The first expectation recomputes the badge expression with the code under test (`ToyCharacter.of(...).colourIn(colors)`); only line 85 (`colors.player(_chosenSlot)`) is an independent value → keep line 85, drop the recomputation.

## Decisions to confirm

- Dot size is the headline's floored font size (gate_banner.dart:27-29), not the "same dp-floor rule" the brief named (g1-report.md Hand-over). It works, but the dot is as big as the button text, so confirm it looks right on the TV.
- A picker missing from the roster paints `colors.player(0)`, which is `playerColors[(0 - 1) % 6]`, the sixth player's color (protocol character.dart:144). It is a palette color, not a fallback color; confirm.
- e4's out-of-allow change to `local_shop_panel.dart` (e4-report.md item 5) is accepted "as recorded" by g3 (g3-report.md Questions 2). Confirm, since it was not a wave1 job.
- g2 makes `roundFor` throw rather than return a fake round (g2-report.md Decisions). Safe: the stop returns before building a round, and the throw fails the test.

## Could not check

- Test results per test: run.log has only the file-level line "gate_banner_dot_test.dart fails on the old code" (run.log:17). The per-test claims (chosen and border tests fail on old code; no-character test passes on old code) rest on g1-report.md; I did not run the tests.
- Test counts in the reports ("3 OK", "5 tests", "18 tests", "154 tests") are not in run.log; not verified.
- Visual size of the dot and of the `x2` chip under the TV look: no screenshot.
- g3-report.md Notes: a blank line appeared in night_text.dart that the worker did not write. The diff shows it as harmless (night_text.dart, the added blank line before the `lastRoundChip` doc). Cause unknown.
- Docs outside the job (docs/briefs/m17/flow4a/REPORT.md, e4-report.md) mention the gate banner; I did not check whether they describe the old dot size.

## Commit message

review: flow4afix wave1 (g1-g3) findings report

Read-only review of the g1, g2 and g3 commits against the guidelines,
the review rules and their briefs. Writes findings only: one must
(a no-character dot test that passes on the old code), five shoulds
(roster-missing picker untested, dot size untested at a second size,
unit-less dotSize, unused parameters, unawaited stop in a test)
and four coulds. No code changed.

## Status row

flow4afix wave1 review done: g1-g3 reviewed, 1 must, 5 should, 4 could, report written; open: Claude to decide the fixes and the dot-size and out-of-allow decisions.

## Delete

- none
