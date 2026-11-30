# flow4b f4 report: the phone shop says Road is finished before Need Bolts

## Summary

Done. A greyed card now reads Road is finished when no tile is left, even with Bolts short; otherwise it reads
Need N Bolts when Bolts are short, as before.

Changed:
- `packages/party_host/lib/src/ui/local_shop_panel.dart`: new optional `int? tilesLeft` (dartdoc says why, and that null
  keeps the old Bolts-first order). `_reasonFor` now skips the Bolts reason when `tilesLeft == 0`.
- `packages/party_host/lib/src/ui/city_stop_panel.dart`: `_localPanel` passes
  `tilesLeft: math.max(0, roadLength - 1 - tilesBuilt(id))` (null when there is no night). Added
  `import 'dart:math' as math;` for `math.max` (needed for the clamp; not in the brief's list, flagged below).
- `packages/party_host/test/local_shop_panel_test.dart`: `_pump` takes `tilesLeft`; `_frames` gains a 640x360 phone frame
  (960x540 at scale 0.667, the frame `arena_results_frame_test.dart` uses for a 640x360 device); two new tests.

Tests (tests-first, then the fix):
- `a greyed Build with no tile left reads Road is finished, even with Bolts short`: tilesLeft 0, bolts 1, Build cost 3
  reads `Road is finished`; `Need 3 Bolts, you have 1` absent. Runs at all looks and all 4 frames.
- `a greyed Build with tiles left and Bolts short reads Need 3 Bolts, you have 1`: tilesLeft 3, bolts 1 reads
  `Need 3 Bolts, you have 1`; `Road is finished` absent. Runs at all looks and all 4 frames.
- Existing card-fit and reason tests now also run at 640x360 (via `_frames`); all pass.

Before the fix, `tools/mine.sh` failed at compile time (`tilesLeft` not a parameter), not on the behaviour, so the two
new tests were not seen failing on the old behaviour; they are checked only after the fix.

Checks run in this job:
- `tools/mine.sh` (run twice: once after the tests, once after the fix): `OK 32 tests packages/party_host`,
  `RESULT: ok: 3 file(s) formatted, 1 package(s) analyzed, 1 package(s) tested`.
- `dart analyze` on the three changed Dart files: `No issues found!`.
- Line counts: panel 220 (was 213), city panel 169 (was 168), test file ~330. All under 380.

Review-rules part A self-check:
1. Host setups: the reason text is shared by the TV and phone looks of the panel; tested by the two new tests at every
   look. Not checked on a device.
2. Kept state: none added; `tilesLeft` is read from the night on each build.
3. Combinations: the reason only shows on a greyed card, so the pause menu, host away, "Get ready", dropped link and
   results are not affected; not separately tested.
4. Folder and allow: only the four allowed files plus this report.
5. Stops: none.
6. Looks: the new tests run at every look and at 640x360 (960x540 at 0.667) plus the three existing frames.

## Decisions

- `tilesLeft` is `roadLength - 1 - tilesBuilt`, as the brief states (clamped at 0 with `math.max`). See question 1: this
  differs from the engine's own `night.tilesLeft(id)`, which does not subtract 1.
- Tests went into the existing `local_shop_panel_test.dart`, as the brief names it. The G9 rule is that new tests go in a
  new file; the allow list has no new test file, so I did not create one.
- `null` `tilesLeft` (no night) keeps the old reason order, so a caller that does not pass it behaves as before.

## Hand-over

Not staged or committed. Nothing outside the allow list touched. No device check.

## Questions

1. The brief's formula `roadLength - 1 - tilesBuilt` is one less than `CityNight.tilesLeft`, which is
   `roadLength - tilesBuilt` and includes the Plaza (`city_night.dart:91-92`). The engine lets a player build the last
   tile while `tilesLeft` is 1, so with that tile left and Bolts short the phone would say `Road is finished` where
   the engine would still allow a build. Should the panel use `night.tilesLeft(id)` instead? That is a one-line change
   in `city_stop_panel.dart`.
2. `math.max` needs `import 'dart:math' as math;`, which the brief did not list. Confirm that is fine, or tell me a
   form you prefer that avoids the import.

## Commit message — a draft

Shop: Road is finished before Need Bolts when no tile is left

The phone shop greyed a Build card for Bolts short even with no
tile left to build, so it named the Bolts. LocalShopPanel now takes
an optional tilesLeft: at 0 a greyed card reads Road is finished;
otherwise Need N Bolts shows when Bolts are short, as before. The
city stop passes roadLength - 1 - tilesBuilt, floored at 0.
Tests cover tilesLeft 0 and 3 at every look, including 640x360.
Open: confirm the -1 against CityNight.tilesLeft (question 1).

## Status row

m17 flow4b f4: greyed shop card reads Road is finished before Need Bolts when no tile is left, tested at all looks and 640x360; open: confirm tilesLeft formula (-1 vs CityNight.tilesLeft).

## Delete

- none
