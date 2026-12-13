# Lightkit guide

The lightkit is the shared lighting code in `packages/toy_look`. It follows the lighting standard in
[lighting.md](lighting.md). Every board uses these pieces, so a board never builds its own light, time or color.
The kit has no visual change of its own; each board adopts it in the order set in lighting.md.

The public API is exported from `package:toy_look/toy_look.dart`. The test helper is
`package:toy_look/toy_look_testing.dart`.

## ToyLight (toy_light.dart)

Every light, shadow and tint color lives here. Use it instead of a color literal.

```dart
final pool = Paint()..color = ToyLight.lampGold;
final shadow = Paint()..color = ToyLight.shadowViolet;
```

The file also holds the day and night flower sets (`flowersDay`, `flowersNight`), the night berry, and the three night
tints (`nightTint`, `nightScrim`, `nightTreeShadow`). Example: `lightkit_examples_test.dart`, example 1 (the lamp head
is lamp gold at t = 0). Unit tests: `toy_light_test.dart`.

## ToyBoardTime and toyLightTime (toy_board_time.dart)

`ToyBoardTime` carries a board's time of day, which is `ToyTime.day` or `ToyTime.night`. Mix is already resolved by
party_host before it gets here. A board with no scope reads night.

```dart
final time = ToyBoardTime.of(context); // ToyTime.day or ToyTime.night
final board = ToyBoardTime(time: ToyTime.night, child: child); // the host puts this above each game or map
```

`toyLightTime(context, t)` returns `t` while motion and Effects are on. Under calm, or with Effects off, it returns a
pinned 0, so every light holds its still pose. Every light animation reads its clock through it. Example:
`lightkit_examples_test.dart`, example 3 (day and night read from `ToyBoardTime`) and examples 4 (calm and Effects
off). Unit tests: `toy_board_time_test.dart`.

## Toy motion functions (toy_motion.dart)

These are pure functions. Each returns 0 at t = 0, so the still frame matches the static art.

```dart
final sway = toyTreeSway(t, index); // Offset, horizontal, up to toyTreeSwayUnits
final bush = toyBushSway(t, index); // Offset, up to toyBushSwayUnits
final lean = toyBigTreeSwayAngle(t, index); // radians, index 0 to 3
final flicker = toyLampFlicker(t, seed); // -1 to 1, seeded period
final pulse = toyWindowPulse(t, phase, periodBase, periodSpread, flickerBase, flickerDepth); // unclamped
```

`toyLampFlicker` takes optional `base` and `spread` periods. `toyWindowPulse` is unclamped, so clamp it to 0 to 1 when
you need that. Example: `lightkit_examples_test.dart`, example 2 (trees and bushes sway 0 at t = 0 and do not move in
step). Unit tests: `toy_motion_test.dart`.

## ToyGlowLamp, ToyGlowFieldImage and ToyGlowCaps (toy_glow_field.dart)

A `ToyGlowLamp` is one lit lamp, placed in tile units. `ToyGlowFieldImage` bakes all the lit lamps into one image, so
the pools are drawn once per frame, not once per light. `ToyGlowCaps` holds the caps: channel max 235, +25% lift, and
+15% on pale tiles.

```dart
final field = ToyGlowFieldImage(gridSize: gridSize, caps: const ToyGlowCaps());
await field.update(lamps, isPale, time: ToyBoardTime.of(context));
if (field.image != null) canvas.drawImage(field.image!, Offset.zero, Paint());
// call field.dispose() when the board leaves
```

`update` rebuilds only when the lit set or the time changes, and the time is part of the key. Examples:
`lightkit_examples_test.dart`, example 1 (one lamp pool) and example 5 (caps hold the pool at 25%). Unit tests:
`toy_glow_field_test.dart`, `toy_glow_field_time_test.dart` (day, night, day rebuilds), `toy_glow_caps_test.dart`.

## ToyRecordingCanvas (toy_look_testing.dart)

This test-only canvas records the draw calls a painter makes, in order, with their paint color, so a test can compare
two frames.

```dart
final canvas = ToyRecordingCanvas();
painter.paint(canvas, const Size(20, 20));
expect(canvas.calls.map((c) => c.name), ['drawRect', 'drawCircle']);
```

Each call is a `ToyDrawCall` (name, args, paint). State changes are ignored, so a test must not depend on them. Example:
`lightkit_examples_test.dart`, example 2 (the grove records `drawRect` then `drawCircle`). Unit tests:
`toy_look_testing_test.dart`.

## The two lint tests (lighting_lints_test.dart)

- **T3** fails when a board's lib builds a `ToyLook(` outside the allow list.
- **T4** fails on a new `Color(0x` literal in a board's lib outside `toy_light.dart` and the palettes.

Each has a scanner self-test that plants a violation and checks it is caught. An existing literal is listed in the
allow list and paid down board by board (lighting.md, section 3).

## How a board adopts the kit

1. Put the board's day and night art on `ToyBoardTime`: read the time with `ToyBoardTime.of(context)` and never resolve
   Mix yourself.
2. Draw every toy shape with `toyShape(canvas, path, color, style, shade: ToyLookScope.of(context).shade)`. Build no
   `ToyLook(`.
3. Take every light, shadow and tint color from `ToyLight`. Add no `Color(0x` literal in the board's lib.
4. Read each light animation's clock through `toyLightTime(context, t)`, and use the motion functions above.
5. Bake the night pools with `ToyGlowFieldImage`, and dispose it with the board.
6. Write the T1 to T7 tests (see `docs/test/lightkit-test-plan.md`).
7. Pass the bench gate in lighting.md, section 5, before merge.
