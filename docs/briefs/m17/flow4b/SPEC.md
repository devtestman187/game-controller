# flow4b SPEC (mockup batch, owner rule Nov 29: "The city rush mode should feel a true party game")

Sources: mockup deck claude.ai/artifact/Qesc8AcF6qow8qK9MuP3e1 (panel 1 "TV map", panel 3 v2 "Build stop", panel 4 "Gates"; values below are read from its canvas code), E:/AI/m17-scoping/city-map-spec.md, DECIDED lines in E:/AI/m17-scoping/M17b-batches.md (L171, L183, L184, L185), E:/AI/m17-scoping/RESUME.md L421. No protocol, wire or snapshot change: MatchSnapshot.version stays 2, maxCards stays 6.

## Must-haves (verbatim from the sources)
- M1/M2 (RESUME L421; DECIDED L171 "3A"): "tile-by-tile stop reveal with overtakes on the TV map, 4th seat not cut off"; "3A stop tile-by-tile reveal with overtakes, 4th seat not cut off, phone shop Bolt balance + road view + all cards in landscape + reason when Build greyed". Owner: "overtakes shown on the TV map, not a text reveal".
- M3: 4th seat not cut off.
- M4-M7 (RESUME L421): "phone shop Bolt balance + road view (say: reuse city_map_view or a simple strip) + all cards in landscape + reason when Build greyed."
- M8-M11 (DECIDED L184, owner A): "gate banner width cap is a NAMED flow4b job: right edge stops at the left column; re-check no countdown overlap on TV/tablet/phone host (phone wraps taller: fallback = start right column below banner bottom or one-line why-text on phone); side-by-side PNGs; banner covers top of map (phone ~22% height) - matters for tile-by-tile reveal; device check: read the covered card text, dot size on TV + phone host; Escape under last-round beat also in flow4b."
- M12 (L183): Escape under the "Last round" beat (night_scoreboard_screen.dart:149): Escape must not dismiss or act under the beat; add a test.
- M13 (device only, deferred to the owner): read the covered card text and dot size on a real TV and phone host.

Phone-host facts (today): banner bottom y 127 (3 rows), countdown (city_stop_view.dart:176, key stopTimer) starts y 202; capped to ~420 px the banner could be ~6 rows.

## Frames (renders into E:/AI/m17-scoping/flow4b-renders/)
TV 960x540 @2.0; tablet 960x600 @1.333; phone host 1200x540 @0.667; phone landscape shop (frame 640x360 logical or the real host phone frame) where the shop applies.

## S1 TV stop reveal (M1, M2). The mockup has no reveal frame; these values are the spec.
- After the stop closes, the map shows the board BEFORE the stop, then adds the built tiles one at a time, round-robin by seat (seat 1 first): one tile per step, each player's next tile in turn, until all builds are shown. The final frame equals the board after the stop.
- A step builds one tile: that road's tilesBuilt +1 (tile gets the cream slab + player-color stud, per panel 3 v2: studs are the owner's color).
- Overtake: lead = tilesBuilt of a player's road; a step is an overtake when the builder's lead becomes strictly greater than another player's lead that was above 0 and >= the builder's before. The map shows a callout pill "<A> passes <B>!" (Fredoka 600, paper #FFF6E3 fill, ink #1E1646 3 px outline, radius full, color dot of A at left) at the top center of the MAP column (never over the right column or the timer), key `stopOvertake`.
- Timing: step 600 ms; an overtake step holds 900 ms longer; first step starts 400 ms after the reveal; settle 2000 ms after the last step; whole reveal capped at 20 s (steps speed up evenly if over). The stop view's timer reads "Time is up" meanwhile (unchanged).
- No text reveal replaces it: the seat rows keep reading each choice (existing), the map is the main event.
- The gate banner must not cover the map during the reveal (S4).

## S2 4th seat (M3)
- At 4 to 8 seats, every `stopSeat-<id>` row lies fully inside the seat column's viewport at TV, tablet and phone host, with no scrolling needed. Rows may go to two columns when height is short. Row text floor: 12 dp real.

## S3 Phone shop (M4-M7); mockup canvas 640x360 (panel 3, "Player 3's phone"), colors from toy look
- Bolt balance: pill (10,10,236,40) r20, paper #FFF6E3, ink outline 3; bolt icon gold #FFD23F at (34,30) r11; text "You have N Bolts" Fredoka 600 21 ink centered at (146,31). Singular "You have 1 Bolt".
- Road view: card (10,58,300,186) fill #2A2270 r20 outline 3; title "Your road to the Plaza" Nunito 13 #9289D6 at (24,74). Tiles in a row/path from the player's start to the Plaza (5 road tiles + Plaza). Built tile: cream #FFEFD0, dashed center line #B3A285, stud in the owner's player color; unbuilt: tray #3D3592 with dashed #9289D6 outline; Plaza: cream with gold star; the token's head stands on its tile (r = 0.24 tile); pill "Free" (green #2FCB74, 12 px min) above the next built tile; with Build picked, the tiles the pick would build are gold (#FFD23F at 45%) with dashed gold outline and the pill "Up to here" (gold) over the last. DECISION: a simple flat strip (6 cells), not the iso projection and not city_map_view; the mockup's iso look is deliberately not copied (owner allowed "a simple strip").
- Cards (right side, 320,58,310 wide in the mockup): Build "Build" Fredoka 22 + "3 Bolts a tile"; Save "Save" + "+2 Bolts"; every card visible at once on a landscape phone (no clipped or scrolled-away card; 2 columns of compact tiles when the height is short; tap target >= 48 dp).
- Greyed Build: the card stays greyed (opacity .45) and shows the reason under its title, Nunito 13+ (12 dp real min): "Need 3 Bolts, you have 1" when Bolts < cost; "Road is finished" when nothing is left to build; "Gate is closed" is not used (the Build card opens it).
- Lock in: (10,254,620,64) green #2FCB74 r22, "Lock in" Fredoka 600 32 white; summary line Nunito 15 white below it; note "Driving on built road is free and automatic" Nunito 15 #9289D6 (existing text where it exists).
- Out of scope: title pill, timer dial, legend card, locked-in pill (hud4c).

## S4 Gate banner (M8-M10, named job, owner A)
- The banner's right edge stops at the left column (map side); it never reaches the right column (seats or the shop panel). It sits in the left column above the map in the layout (not an overlay on the map), so it cannot hide map tiles or the tile-by-tile reveal.
- It never overlaps `stopTimer` (city_stop_view.dart:176) or the local shop panel at TV, tablet and phone host: render the three and compare rects (the test fails if they intersect).
- Phone host: why-text cut to one line (ellipsis) when the left column is under 900 frame px wide; banner at most 2 rows. Headline unchanged. Dot: color of the picker, as wide as the headline height (unchanged).
- If none of this fits without a bigger layout redesign: stop and ask the owner.

## S5 Escape (M12)
- While the "Last round" beat (LastRoundBeat, night_flow_controller lastRoundBeat != null) is up, Escape does nothing: no pop, no "End the party night?" dialog under it. After the beat Escape behaves as before.

## Side-by-side acceptance
Independent Sonnet reviewer, no browser tools, call cap 25, compares E:/AI/m17-scoping/flow4b-renders/*.png with this SPEC and the mockup values above and writes E:/AI/m17-scoping/flow4b-sidebyside.md: per must-have M1-M12 PASS / MINOR / FAIL with a one-line reason.
