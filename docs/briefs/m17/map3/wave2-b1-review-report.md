# Review of wave2-b1 (map3 b1: city_marks.dart)

## Summary

- Verdict: **needs Claude** (the 6-parameter `paintCityStrip` signature conflicts with guidelines §3 and was kept because the brief asked for it).
- Counts: must 2 · should 3 · could 6.
- Top three:
  1. `paintCityStrip` takes 6 parameters (the rule is 5); a value object is needed, which changes the briefed signature.
  2. Every pixel test uses the TV look only; the menu look is not tested (review-rules A6).
  3. Two sizes in the file are decisions not in the spec or the report: the Bolt icon (36 units) and the sticker drop (4 units).

## Findings

- **must** packages/party_host/lib/src/city/art/city_marks.dart:155 `paintCityStrip` has 6 parameters (canvas, stage, look, cards, phone, pixelRatio); the rule is at most 5 → group `phone` and `pixelRatio` in a small value object, and tell Claude the brief's signature changes.
- **must** packages/party_host/test/city/art/city_marks_test.dart:49 the only look is `ToyLook.build(palette: ToyPalette.sunny, tv: true)`, so no size is tested under the menu look (review-rules A6) → run the name tests and the strip tests again with the menu look (`tv: false`), or use the all-looks helper in test/support/all_looks.dart.
- **should** packages/party_host/lib/src/city/art/city_marks.dart:79 `_boltUnits = 36` (the Bolt icon's size) and :49 `_stickerDropUnits = 4` are in neither the spec nor the report's Decisions list → add both to the report's Decisions with their reason, or take the values from the spec.
- **should** packages/party_host/lib/src/city/art/city_marks.dart:178-179 the text floor in `_fontUnits` is untested: no test would fail if `math.max` were removed → add a test at a small stage (for example `Size(480, 270)` at pixel ratio 1, where the floor is 48 units against a 26-unit base) that checks the name's text is drawn at least 12 px tall.
- **should** packages/party_host/lib/src/city/art/city_marks.dart:66-67 and :155 the doc says "Up to eight cards", but nothing caps the list; 9 cards span 9×214 + 8×16 = 2054 units, wider than the 1920-unit stage → assert `cards.length <= 8` (the brief's cap) or document the limit at the call site.
- **could** packages/party_host/lib/src/city/art/city_marks.dart:163-165 the `isEmpty` early return is redundant: with an empty list the loop draws nothing anyway, and the empty-strip test (test:144-151) passes with the guard removed → delete the guard, or keep it and say in its doc why.
- **could** packages/party_host/test/city/art/city_marks_test.dart:71 the expectation repeats the 0.3 literal of `_districtLightenShare` (city_marks.dart:28) → name the share as a test constant with its spec reference, so a change to one side shows.
- **could** packages/party_host/lib/src/city/art/city_marks.dart:129, :227 and :248 the fills come from fixed `CityPalette` colours (paper, gold) although `look` is passed in, so a look swap will not reach them (review-rules C, look-and-sound row) → take the paper and gold fills from `look.colors` when the look has them.
- **could** packages/party_host/lib/src/city/art/city_marks.dart:1 and :6 the library doc puts a job label ("M17 map3 b1") and a job reference ("a later job") in the code → drop both; say what the file draws.
- **could** packages/party_host/test/city/art/city_marks_test.dart:18 and :118-129 the phone test runs at the TV size (960×540 at 2.0); the phone frame (1200×540 at 0.667) is not tested, so the phone floors (36 and 46 units) are not checked at the phone's scale → add one phone-frame case (the report's question 4).
- **could** docs/briefs/m17/map3/b1-report.md:39 the Hand-over lists three leftover files to delete by hand, but the Delete section (:63-65) says none; a Glob in this worktree finds none of them → say where they are, or drop the claim.

## Decisions to confirm

- Plaza pill fill is `CityPalette.paper` (city_marks.dart:129): the spec gives no colour; `look.colors.paper` would be the look-aware choice. Confirm.
- `paintCityStrip` keeps the brief's 6-parameter signature (city_marks.dart:155): this is a brief-versus-rule conflict; the worker should have stopped (the brief says so). Claude to decide.
- Bolt icon 36 units and sticker drop 4 units (city_marks.dart:79, :49): not in the spec or the brief, and not listed. Confirm the values.
- `shadowAlpha: 0` switches off the look's own shadow (city_marks.dart:189): the report says so, and the sticker shadow is drawn by hand. Consistent with the code; listed.
- Tests-first is exempt (new file). The run log's "fails on the old code" for `city_marks_test.dart` (run.log:96) is true only because the file did not exist before; it proves nothing about the tests. Confirm that is accepted.

## Could not check

- The worker's `tools/mine.sh` result (`OK 20 tests`), `dart format` and `dart analyze` were not run: this review is read-only.
- Bolts numbers of four or more digits: whether they reach the Bolt icon depends on the glyph widths, which I did not measure. From an estimate of about 0.55 to 0.6 em per digit, a 4-digit number at 46 units (phone) starts about 88 to 98 units from the card's left edge, and the Bolt spans about 85 to 107 units. Likely overlap on the phone; not measured.
- Expected values in the centring test: I recomputed from the geometry. 4 cards: first ink about 270, last about 690 (report: 270 and 689), centre 480. 8 cards: first about 40, last about 920 (report: 40 and 919), centre 480. They agree within 1 px.
- The district keys of `CityPalette.districtColour` (toy_city_palette.dart:38-50) against the corner IDs at city_marks.dart:56-59: not read in full; the test would throw if they did not match.
- The leftover files `.b1-mine.tmp` and `b1-debug-*.txt`: not present in this worktree; they may be in another checkout.
- Whether the pixel tests fail without the code (the worker's proof): not run.

## Commit message

map3 wave2-b1 review: findings only, no code changed

Review of the wave 2 b1 job (city_marks.dart and its test) against the
coding guidelines, review rules and its brief. It records 2 must, 3 should
and 6 could findings in docs/briefs/m17/map3/wave2-b1-review-report.md.
The 6-parameter paintCityStrip signature needs Claude's decision. No code
or test was changed.

## Status row

wave2-b1 review: needs Claude. 2 must (paintCityStrip has 6 parameters; menu look untested), 3 should, 6 could; no code changed; Bolt and sticker sizes and the Plaza fill await confirmation.

## Delete

- none
