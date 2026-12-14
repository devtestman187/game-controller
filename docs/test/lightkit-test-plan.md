# Lightkit test plan

This plan covers the shared lighting kit (lightkit-guide.md, lighting.md). It has three parts: the L1 proofs that the
kit is in place with no visual change, the per-board adoption checklist (T1 to T7), and the first adoption targets for
Wind-Up Rally.

## a. L1 proofs

### City draw record

- Test: `packages/party_host/test/city/art/city_light_record_test.dart`. It records the City light draws by day and by
  night, at t = 0 and t = 2.5 s, and for the Mix day, night, day sequence.
- Fixtures: `packages/party_host/test/city/art/fixtures/city_light_record_*.txt` (day_t0, day_t2_5, night_t0,
  night_t2_5, mix_day_night_day).
- Fixture commit: `0309f82fc0a362525540cafce9dc8a8e6ad1205f`. The fixtures were not regenerated after it. Regenerate
  one only with a picture check: a missing fixture is written from the code's record and fails once, so check the file
  before you rerun.

### Kit tests

| Piece | Test file |
|---|---|
| ToyLight colors | `packages/toy_look/test/toy_light_test.dart` |
| ToyBoardTime and toyLightTime | `packages/toy_look/test/toy_board_time_test.dart` |
| Toy motion functions | `packages/toy_look/test/toy_motion_test.dart` |
| Glow field image | `packages/toy_look/test/toy_glow_field_test.dart` |
| Glow field time key | `packages/toy_look/test/toy_glow_field_time_test.dart` |
| Glow caps (T5 caps) | `packages/toy_look/test/toy_glow_caps_test.dart` |
| Recording canvas | `packages/toy_look/test/toy_look_testing_test.dart` |
| Worked examples 1 to 5 | `packages/toy_look/test/lightkit_examples_test.dart` |
| Lint T3 and T4 | `packages/toy_look/test/lighting_lints_test.dart` |

## b. Per-board adoption checklist

Each board passes T1 to T7 from lighting.md, section 7. Write each one with the kit helper named here.

- **T1 Frozen.** Under calm and again under Effects off, the light and foliage layers record the same draw calls at t
  and at t + 1 s. Use `ToyRecordingCanvas` and `toyLightTime`. Game pieces may move.
- **T2 Time.** The board reads `ToyBoardTime`. Day and night paint differently. Mix follows the game order. Use
  `ToyBoardTime(time: ...)` in the test and compare the two recordings.
- **T3 Shade.** No `ToyLook(` constructor in the board's lib. The lint test in `lighting_lints_test.dart` checks it.
- **T4 Colors.** No new `Color(0x` literal outside `toy_light.dart` and the palettes. The same lint test checks it.
- **T5 Pools.** Use `buildToyGlowField` and `ToyGlowCaps`. The channel max is 235 or less. The overlap max wins. The
  worst 2x2-tile window, with halos included, stays within the caps. The image is rebuilt only on a change, and a day,
  night, day sequence ends on a fresh day image.
- **T6 Readable.** Text contrast of at least 4.5:1 is measured over both the day and the night board. The play area
  keeps at least 95% of its pixels above luminance 0.12, by day and by night.
- **T7 Budget.** A counted draw budget test covers paths, image draws and shader draws, at normal and low detail.

### Bench gate (lighting.md, section 5)

A new board, or a new light piece on an existing board, passes the speed bench before it merges:

- 3 runs for each cell, with a same-build p95 spread of 7% or less;
- a p95 ratio new/old of 1.15 or less, or both p95 under 16.7 ms;
- dropped frames (over 25 ms) at most the old count + 1 point;
- on the Windows TV, p95 under 16.7 ms and at most old + 1.5 ms;
- the tablet emulator, on software drawing, gives the ratio.

The bench covers every board, by day and by night.

## c. Wind-Up Rally (rally_game): first adoption targets

Wind-Up Rally is L3 in lighting.md: the night board onto the kit, then the day board. Its view code is in
`packages/rally_game/lib/src/view/`.

1. **Sway.** `rallySway` (`rally_scenery.dart:96`) is a shared sine on a 2.4 to 3.9 s period. Move the tree and bush
   sway to `toyTreeSway` and `toyBushSway`. The rally periods are shorter than the toy tree range (3 to 5 s), so the
   change of period is a design call for main, not a silent change.
2. **Color literals.** Move the literals to `ToyLight`:
   - `rally_car_painter.dart:68`, `:74` (glass and CPU grey, board base colors: keep them in the palette);
   - `rally_car_painter.dart:88` and `rally_item_painter.dart:51` (`_shadowColor` is black at 25%; lighting.md says
     never black, so use `ToyLight.shadowViolet`);
   - `rally_track_painter.dart:26` (`rallySkidColor`);
   - `rally_toasts.dart:34` (`_neutral`);
   - `rally_viewer.dart:209` (the default car body).
3. **Glow pools and flicker.** `rallyLampGlow` (`rally_scenery.dart:103`) draws the lamp pool. Bake the night pools
   with `ToyGlowFieldImage` and `ToyGlowLamp`. Its flicker uses `rallySway` (line 104); move it to `toyLampFlicker`.
4. **Calm and Effects off.** Today most of these gate on `normal` (the detail level) only, not on calm or Effects, and
   the warning blink (`rally_item_painter.dart:262`) is not gated at all. Read the clock through `toyLightTime` at each
   site:
   - sway, `rally_scenery.dart:130`, and lamp flicker, line 133;
   - item bob, `rally_item_painter.dart:81`;
   - car bob, `rally_car_painter.dart:110`;
   - the warning blink and the rabbit hop, `rally_item_painter.dart:262` and `:293`, and the critter hop,
     `rally_scenery.dart:224`.
   The painters take `time` as a number, not a `BuildContext`, so the caller passes the pinned time from the widget.
5. **Rally bench scene.** Add a rally scene to the bench, by day and by night, with the T1 to T7 tests above. The bench
   gate in section b applies before merge.

### L3-1 proofs (committed before any rally lib change)

The draw record, its pixel digests and the T1 test were committed first, at `702dbce7e`, so that later commits can be
checked against them:
- `packages/rally_game/test/rally_light_record_test.dart` records the pools, tree shadows, items, cars, scenery and
  glow draws, and the byte digest of the rasterized board, at t = 0 and 2.5 s, at normal and low detail. Fixtures:
  `packages/rally_game/test/fixtures/rally_light_record_*.txt` (normal_t0, normal_t2_5, low_t0, low_t2_5). It also
  pins `rallySway` and the four glow colors, and proves that CRLF fixtures compare equal.
- `packages/rally_game/test/rally_light_calm_test.dart` is T1 for Rally: under calm and under Effects off, the board
  records the same calls and the same digest at t and t + 1 s.
- `packages/rally_game/test/rally_light_bob_test.dart` is main's bob target (stricter than T1): under calm and
  Effects off, the item bob and the car bob hold their t = 0 pose, and the cars still move. It is red until L3-2.

Next step for main: decide the rally sway period change (item 1) before the L3 plan is written.
