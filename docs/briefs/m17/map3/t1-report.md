# map3 t1 — the player's own character as a map token (report)

## Summary

New files only; nothing imports them yet. `city_tokens.dart` and the overlay painter are untouched.

- `packages/party_host/lib/src/city/art/city_palette.dart` (new): `CityPalette` (the spec (c) hex colours, `districtColour`), `cityPlayerColour(seat)` (six colours, seat % 6), `cityMix`, `cityLighten`, `cityDarken`.
- `packages/party_host/lib/src/city/art/city_character.dart` (new): `paintCityCharacter` (shadow, ring, three-band head, outline, accessory, number badge), `CityRing` enum and `cityRingFor(seat)`, plus the named share constants.
- `packages/party_host/test/city/art/city_character_test.dart` (new): 5 tests, rendered to a picture and read back as RGBA.

Checks run: `tools/mine.sh` → format ok (3 files), analyze clean on party_host, 5 tests OK. (First run had one analyzer info, a redundant `ImageByteFormat.rawRgba` argument; removed, then re-run clean.)

## Decisions

1. **Ring by seat.** `cityRingFor`: seats 0–5 none, seat 6 dashed, seat 7 and any later seat dotted. The brief named only 6 and 7; a later seat is dotted so the function is total.
2. **Dash and dot.** Dashed uses `paintDashedEdge` with its default dash (`toyDashOn`/`toyDashOff`). Dotted is a round-capped dash of 0.1 outline widths with a 2.0 outline-width gap.
3. **Three bands.** The spec gives the highlight as "lightened to 30%" and the shade as "from 75% of the height" but no shade strength. I chose: top highlight covers the top 30% of the head height, lightened 30% toward white; bottom shade starts at 75% of the height, darkened 25% toward black (`cityShadeShare`). The head centre (50% height) is the base colour.
4. **Outline and bands are drawn by hand, not `toyShape`.** The bands are clipped to the head, then the ink outline is stroked on top. `look.shade` is not used for the head, so the shader does not double-shade it. The badge disc does use `toyShape` with `look.shade`.
5. **Ink and paper come from the look** (`look.colors.ink`, `look.colors.paper`), like the existing city tokens. `CityPalette.ink` and `CityPalette.paper` hold the spec's values for the palette itself.
6. **`cityAbsentMixShare` = 0.6** is defined in the character file, not imported from `city_tokens.dart`, so the new file does not depend on the old one that the cutover will remove.
7. **Badge number.** Drawn with its own `TextPainter` (font size = badge radius, weight 700), not `paintCityLabel`, for the same reason as 6.
8. **`districtColour` takes the corner id** ('cog-hill', …) and keys on the part before the first dash. An unknown id throws `ArgumentError`. The brief wrote the ids as 'cog', 'candy', and so on; the rules use the longer ids, so I matched those.

## Computed test values

- Canvas 200×200, foot (100, 150), head radius 30 → head centre (100, 123) (150 − 0.9 × 30 = 123).
- Ring radius 30 × 1.24 = 37.2. Sampled every degree from 90° to 180° (lower-left quarter, screen y down), where no accessory or badge is drawn.
- Ink pixel: alpha > 0.5 and colour gap < 1e-4 to the look's ink. The shadow is 40% alpha, so it does not count.
- Accessory region: rows y < 93 (head top = 123 − 30). Seats 0 (ears) and 1 (antenna) are compared pixel by pixel there; the test needs at least one difference.
- Absent: head centre colour must equal `cityMix(cityPlayerColour(0), CityPalette.board, 0.6)` within 1e-4 (sum of squared channel gaps), and must differ from the present colour.
- Tolerance 1e-4 is about 6 8-bit steps of the summed squared gap; one 8-bit step per channel is about 1.5e-5.

## Self-check (review-rules part A)

1. Host setups: not applicable. Nothing is wired to a host yet; the character is only drawn in tests. Covered at the cutover.
2. Kept state: none. The painter is stateless; each call draws on the canvas it is given.
3. Combinations with the pause menu, away, "Get ready", links, results: not applicable until wired.
4. Stayed in `allow:`: yes, four files only.
5. Stop: none needed.
6. Every look: the test uses the menu look only (`ToyLook.build(tv: false)`). The character has no fixed pixel height; it scales with `headRadius`. The TV look is not tested here; the cutover job should add it when the token is placed.

## Hand-over

Questions for the reviewer:

1. The brief's `paintCityCharacter` has six parameters counting the canvas (canvas plus five named). The guideline says at most five. I kept the brief's signature; a value object for the foot/head/seat/look group would fix it if wanted.
2. Shade strength (decision 3): 25% is my choice. Confirm or give the number.
3. Should `districtColour` accept the short names ('cog') as well as the corner ids?
4. The number badge is painted with its own text style rather than the look's body type. Say if the badge should use `look.type.body`.

Suggestions for the cutover (not done here):

- Add a TV-look case (`tv: true`) to the tests when the token is placed on the map.
- The ring test samples only the lower-left quarter, which depends on the accessories all being above the head. If an accessory moves down, the test may need a different arc.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

map3 t1: add the player's own character as a map token (unwired)

Adds CityPalette and cityPlayerColour (the spec's colours, seats 6 and 7 repeat
Blue and Orange), and paintCityCharacter: a shadow, a dashed or dotted seat
ring from seat 6, a three-band toy head with an ink outline, the seat's
accessory, and a number badge from seat 6. Nothing imports the new files yet;
the old disc stays until the cutover. Tests render the character and read the
pixels back (5 cases, menu look).

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

map3 t1: own-character token (paintCityCharacter, CityPalette, cityPlayerColour) done and tested, unwired; open: TV-look test and wiring at the cutover; ring shade strength and the 6-parameter signature need a decision.

## Delete — the files to delete, one `- path` line each (only files you may change), or `- none`. You can't delete files: the script deletes these after you finish.

- none
