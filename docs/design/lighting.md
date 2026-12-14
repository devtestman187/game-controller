# Thumb Party lighting standard

Approved by the owner, Dec 13, 2026. Every game board follows it.

Status: the City light record test exists (party_host test/city/art, with fixtures); boards adopt in the adoption order below.
Kit guide: [lightkit-guide.md](lightkit-guide.md). Test plan: [docs/test/lightkit-test-plan.md](../test/lightkit-test-plan.md).

- Owner decisions it carries:
  - Dec 11: "lots of contrast and vibrant colors. Use lighting to accentuate the scene."
  - Dec 11: night light must not wash to white where lights crowd.
  - Dec 12: the Map setting is Mix / Day / Night, with Mix as the default.
  - Dec 13: Day and Night apply to every game.
  - Dec 10: players as young as 6.

Every board must follow this standard. A board is anything a game is played on or a map is shown on: the City Rush map and every screen that hosts it, Wind-Up Rally, the five Arena maps in both modes, Shape Race, and any game or map added later. Menus and result pages follow only rules 1b, 6 and 7.

## 1. One clock: time of day
- **a.** Every board takes day or night from the Map setting, and from nothing else.
  - party_host resolves Mix to plain day or night for each game, as it does today: the first game takes its time from the Look palette when the night starts, and later games alternate (look_settings.dart:39). ToyBoardTime carries only day or night. No board resolves Mix itself. (Fable, Dec 13.)
  - A screen around a game shows that game's time, the coming game's time (the Dec 12 flash fix).
  - A board never changes time during a round.
- **b.** Menus, results and the phone controller keep the Look setting (Auto / Sunny / Night). It is the app's palette, not a board's time of day. *(Owner, Dec 13.)*
- **c.** Each board has a day look and a night look:
  - **Day:** bright ground, warm sun, colored sun shades under lights, violet shadows.
  - **Night:** the shared night ground tint, light pools under lights, glowing accents.
  - A board with no day art yet shows night, never a half-day.
- **d.** The time reaches game packages through one toy_look scope, `ToyBoardTime`. party_host fills it from the Map setting. Game packages never import party_host.

## 2. The light stack (draw order on every board)
1. **Board.** Ground, paths and static props, baked once for each size, time and look.
2. **Shadows.** Contact shadows under every standing thing (props, pieces, cars). Day sun shadows away from the light.
   - One color, the shared shadow violet. Never black or gray.
   - Static shadows are baked into layer 1.
3. **Shaded shapes.** Every toy shape draws through `toyShape` with the shade from `ToyLookScope`.
   - No painter builds its own `ToyLook`.
   - With a null shade (tests, Effects off), the flat fallback draws.
4. **Light pools.** These are at night only.
   - **Baked:** pools go into one glow image and are composited once. Never one saveLayer per light per frame.
   - **Rebuilt** only when the time of day, a light's on/off state, its color or the board size changes. The time is part of the cache key, so a Mix night that goes day, night, day never shows a stale image. (Fable, Dec 13.)
   - **Overlap:** the strongest pool wins; overlaps never add up.
   - **Caps:** A light raises a pixel's HSV value (V = max(r,g,b)/255) by at most 0.25 over the same pixel with no lights, or 0.15 on pale ground (roads and plaza), measured at the lights' brightest moment. No channel goes past 235. The 235 rule covers what a light adds: art drawn past 235 keeps its own value, and at the edge of such art a light adds at most 3 levels.
   - Stacked lights are checked by measuring the finished lift per pixel (T5); the sum of the lights' alphas is only a design guide.
   - **Spacing:** crowded lights are thinned to one full pool per 1.5 tiles.
   - **Color:** a light that belongs to a player (a road, a car) takes that player's color. Any other light takes lamp gold.
   - **By day:** no pools. Lights cast a colored sun shade instead.
5. **Live accents.** Lamp heads, windows, goal and finish glows, sparkles.
   - They are small and drawn every frame.
   - Flicker and pulse come from one shared function with one rate.
6. **Unlit overlay.** Text, labels, HUD, names and scrims sit above every light layer. Lighting never tints or dims them.

## 2b. Trees, bushes and other foliage
Foliage counts as props, and some of it is also a light. Today's City art is the reference:
- **Trees:** 18 trees whose crowns sway, and 4 big flowering trees whose flowers glow at night (city_big_trees.dart:259-268).
- **Bushes:** about 20, with berries that glow at night (city_life_plants.dart:75-81).
- **Pond:** with a light rim.
- **By day.** Foliage is shaded through toyShape, or drawn as a baked sprite in its day colors. It gets a violet contact shadow and a day sun shadow (layer 2), the same as a house.
- **At night.** Plain leaves and grass take the shared night tint, never black. Glowing parts (flowers, berries, a pond rim) count as lights:
  - Each halo's color comes from `toy_light.dart`, which holds the night flower set: pink, cyan, gold and violet.
  - A halo is drawn inside its own sprite's box. It is a live accent (layer 5) if it sways with the crown, and baked if it doesn't move.
  - Halos count toward the section 2 crowding caps, together with the lamp pools. The test window is the worst 2x2-tile window at the most crowded corner. This is the owner's Dec 11 rule about "lamps and trees in close proximity".
- **Sway.** One shared sway function for each kind, with the periods and reaches it has today:
  - trees: 3-5 s, 3 design units;
  - bushes: 1.2-2.0 s, 1.2 units;
  - big trees: 5.0-6.8 s (city_life_plants.dart:47-50, city_big_trees.dart:282).
  - At t = 0 every sway is 0, so the still pose matches the static art.
  - Sway reads time through `toyLightTime`, so calm and Effects off freeze it with the lights.
  - Plants on one board never sway in step.
- **One set of art.** Every board uses the shared tree, bush and lamp art from toy_look, never a copy in its own package. A board may scale it, but it never recolors it outside `toy_light.dart` and the palettes.

## 3. One color source
- Every light, shadow and tint color lives in one toy_look file, `toy_light.dart`. It holds:
  - the day ambient and the warm sun;
  - one night ground tint, which replaces today's three navies;
  - the shadow violet;
  - lamp gold;
  - the pool caps.
- Board base colors stay in CityPalette and ToyColors.
- A lint test fails on a new light, shadow or tint color literal in any lib outside `toy_light.dart`. Existing literals are listed and paid down board by board.

## 4. Calm and Effects off
- **Freeze, don't remove.** Calm (MediaQuery.disableAnimations) or Effects off freezes all motion in a light: flicker, pulse, sway, drift and crossfades.
  - Lights stay on. Pools and glows are still drawn, at a fixed pose.
  - The board looks the same as a still frame of the moving one.
- **One helper.** `toyLightTime(context, t)` returns a pinned time under either setting, and every light animation reads time through it.
  - A gameplay ticker never stops. Cars, marbles and pieces keep moving.
- **Effects off also turns shaders off**, as today (toy_look.dart:41-42). Every board must look complete with the flat fallback.

## 5. Cost
- **Bake what doesn't move.** Layers 1, 2 and 4 are images, rebuilt only on change.
- **Draw budget test.** Every board has a counted draw budget test covering paths, image draws and shader draws, at normal and low detail.
- **Speed bench.** A new board, or a new light piece on an existing board, passes the speed bench before it merges:
  - 3 runs for each cell, with a same-build p95 spread of 7% or less;
  - a p95 ratio new/old of 1.15 or less, or both p95 under 16.7 ms;
  - dropped frames (over 25 ms) at most the old count + 1 point;
  - on the Windows TV, p95 under 16.7 ms and at most old + 1.5 ms;
  - the tablet emulator, on software drawing, gives the ratio.
- **The bench covers every board, by day and by night.**

## 6. Readable at age 6
- **Text contrast.** Every text on a board is measured over both the day and the night board: at least 4.5:1, sizes per the readability standard.
- **The play area stays bright:** under 5% of board pixels may be near black (WCAG relative luminance below 0.01), by day or by night; text and token boxes are not counted.
- **Light points the eye at the play area.** The brightest pools and accents sit on or next to where players look: roads, track, goal, pieces. They never sit behind text.
- **Grayscale check.** A piece's player color must still tell players apart in grayscale under that board's light.

## 7. Tests every board carries (shared kit in toy_look test helpers)
- **T1 Frozen.** Under calm, and again under Effects off, the light and foliage layers record the same draw calls at t and at t+1 s: pools, accents, halos, sway and the shade pose. Game pieces may move. (Fable, Dec 13: a ticker that never stops can't freeze the whole board.)
- **T2 Time.** The board reads `ToyBoardTime`. Day and night paint differently. Mix follows the game order.
- **T3 Shade.** No `ToyLook(` constructor in a board's lib. A lint test greps for it.
- **T4 Colors.** The literal lint from section 3.
- **T5 Pools.** For the glow image:
  - the channel max is 235 or less;
  - the overlap max wins;
  - the worst 2x2-tile window, with halos included, stays within the caps;
  - the image is rebuilt only on a change;
  - a day, night, day sequence ends on a fresh day image.
- **T6 Readable.** The readability test runs over both the day and the night board.
- **T7 Budget.** The draw budget test from section 5.

## 8. Reviews
- **Coders.** The coder brief says that any slice touching a board follows this standard.
- **Reviewers.** The reviewer brief's Spec lens checks that the board's T1-T7 exist and pass.
- **Exceptions.** A board that can't meet a rule writes down why in its plan. Fable checks it, and the owner approves it with the plan.

## Adoption order
- **L0.** What: The standard goes into the repo. docs/design/lighting.md, linked from look-and-sound.md section 6. The bench gate moves into the doc. Main adds the brief lines (coder, reviewer). Docs only. Waits for: owner approval.
- **L1.** What: The shared kit in toy_look. No visual change. Waits for: L0.
- **L2.** What: City family. City, Title, lobby, map home, shop, opening, stop reveal. Waits for: L1.
- **L3.** What: Wind-Up Rally. Night onto the kit, then the day board. Waits for: L1, and the m17 merge sha that contains slice 5b-8.
- **L4.** What: Arena, 5 maps, 2 modes. Night and day boards. Waits for: L1, a mockup pick.
- **L5.** What: Shape Race. Night and day boards. Waits for: L1, a mockup pick.
- **L6.** What: Pay down color literals. Waits for: each board's step.
