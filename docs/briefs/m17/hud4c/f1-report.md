## Summary
- Done: `CityHud` takes one `CityHudInfo`; the four pieces are a private `_HudPieces` widget (no widget-returning helper); the phone Plaza pill test checks the left edge again, font independent.
- Not wired into any screen; no protocol, wire or snapshot change (MatchSnapshot.version stays 2, maxCards stays 6); city_hud_dial.dart and city_stop_view.dart untouched.
- Tests-first: exempt, a refactor with the same behavior; the test edits only change how CityHud is built, plus one added clearance assertion.
- Checks: `tools/mine.sh` OK: 5 files formatted, party_host analyzed, 73 tests pass (one run, after all edits; its format step rewrote city_marks_test.dart's long expect line).

## Files changed
- `packages/party_host/lib/src/ui/city_hud_info.dart` (new): `const class CityHudInfo` with the seven fields (`secondsLeft`, `totalSeconds`, `game`, `games`, `locked`, `seats`, `isReveal = false`), each with a dartdoc.
- `packages/party_host/lib/src/ui/city_hud.dart`: `CityHud({super.key, required this.info})`; `build` is about 16 lines; the old `_pieces` helper is now `_HudPieces` (a `StatelessWidget` with `stage`, `phone`, `pixelRatio`, `info`); the pixel-ratio comment is unchanged. Pieces read `info.*`; the rest of the file is unchanged.
- `packages/party_host/test/city/city_hud_test.dart`: imports `city_hud_info.dart`; `_pump` builds `CityHud(info: CityHudInfo(...))`; same assertions.
- `packages/party_host/test/city/art/city_marks_test.dart` (phone pill test, about line 297): keeps the centre check (672 units, closeTo 0.5) and adds the left-edge check. Constants inside the test: `fredokaHalfWidthUnits = 144.0` (half of Fredoka's 288-unit phone pill; Ahem would draw it wider, so the width is taken from Fredoka) and `clearanceUnits = 526.0` (the least left edge, m.md step 1).
- `packages/party_host/lib/src/city/art/city_marks.dart:56-61`: `_plazaPhoneCenter` comment rewritten to the measured facts (centre x 672; Fredoka pill about 288 wide, left edge about 528, right of the legend card ending at 518; Ahem 482 wide; real-font clearance read off the hud4c renders).

## Computed test values
- Pill centre x at 672 units; half width 144 units; left edge = 672 - 144 = 528 units.
- Clearance line 526 units; margin 528 - 526 = 2 units. Passes.
- Frame sizes in the HUD test unchanged: TV 960x540 at scale 2.0, tablet 960x600 at 1.333, phone 1200x540 at 0.667; all looks via `forEachLook`.

## Self-check (review-rules part A)
1. Host setups: TV, tablet and phone frames in `city_hud_test.dart` `_frames`; CityHud is not on any screen yet, so no phone-on-this-device or peer setups apply.
2. Kept state: none; CityHud is stateless and holds no state across starts and ends.
3. Combinations with pause, away, Get ready, dropped link, results, leaving: not applicable; not wired.
4. Only the five allowed files changed, plus the report.
5. Stop: none needed.
6. Looks: the HUD test runs every look (`forEachLook`) at the three frames; no fixed pixel height added.

## Decisions
- Kept the centre check beside the new left-edge check, so the test name still matches its assertions.
- Dropped the old comment's "left of the board's bottom corner" claim: the brief's measured facts do not cover it, and nothing in this job measures it.
- `_HudPieces` takes named parameters, as the other private widgets here do.

## Questions
1. Should the phone pill comment keep the "left of the board's bottom corner" claim? It was not measured; I removed it. Say if you want it back with a check.
2. The real-font clearance (Fredoka, phone) is still open until the hud4c renders are read.

## Suggestions
- `_style` and the digits' style are still duplicated in `city_hud_dial.dart` (REVIEW finding 8); a later job.
- The `_pixelRatio` sum in `CityHud.build` still copies `CityMapView` (REVIEW finding 7); a later job.

## Hand-over
- Nothing is wired; `CityHud` now takes `info: CityHudInfo(...)`. Any caller must use the new constructor.
- The phone pill's real-font clearance is still unverified; it needs a Fredoka render check.

## Commit message — a draft
hud4c f1: CityHud takes one CityHudInfo; pill test checks clearance

CityHud now takes one CityHudInfo instead of seven parameters, and its four pieces are a
private _HudPieces widget instead of a widget-returning helper (guidelines §3).
The phone Plaza pill test checks the left edge again: with Fredoka the pill is about 288
units wide, so its left edge at centre x 672 is 528, which clears x 526. The test font is
Ahem, so the width is taken from Fredoka, not measured.
The city_marks comment now states the measured facts. No protocol, wire or snapshot change.
Not wired into any screen.

## Status row
hud4c f1 done: CityHud takes one CityHudInfo, pieces in _HudPieces, phone pill left-edge clearance test (528 >= 526, Fredoka width). Open: real-font clearance at the phone (needs a Fredoka render check).

## Delete
- none
