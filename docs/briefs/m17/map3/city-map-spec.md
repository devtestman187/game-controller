# City Rush map spec (rev 2, for owner approval; no map code written yet)

Sources: approved deck claude.ai/artifact/Qesc8AcF6qow8qK9MuP3e1 (panel 3 v2 mapScene/dBuildTV is the style), city-rush-plan.md :287, M17b-batches.md DECIDED lines (Nov 28-29), code read-only in game-controller-m17 (city/ rules, board, city_night, gate_round, art/*). Owner decisions: 1A rebuild to the mockup; A second road only when 5+ play; 2A player-colour characters + Bolts strip + names (see the phone note in (d)); 4A bigger gate marker. Visual: city-map-preview.html (https://claude.ai/artifact/3iRz5rQanezBZm75oJAkgU).

## (a) Projection and frames
- Design stage 1920x1080 units. Iso 2:1: a tile top is a diamond 120 wide x 60 tall (tw=120). Q(gx,gy,h) = (960 + (gx-gy)*60, oy + (gx+gy)*30 - h*120), oy = cy - 13*tw/4.
- Board 13x13 tiles (gx,gy 0..12), drawn by diagonal gx+gy. Diamond 1560 wide x 780 tall. Slab depth 8.4 (0.07 tw); left face 30% darker, right face 46% darker, 1.4 ink outline.
- Board centre cy = 520 (the mockup used 546; moved up 26 so the bottom vertex ends at y=910 and clears the Bolts strip). Apex y=130.
- Scale u = min(W/1920, H/1080) logical, stage centred, spare bands filled with backdrop only. Physical px per unit = u * pixel ratio:
  - TV 960x540 @2.0: u=0.5, 1.0 px/unit (1920x1080 px), tile 120 px.
  - Tablet 960x600 @1.333: u=0.5, 0.667 px/unit (stage 1280x720 px, 40 px spare top and bottom), tile 80 px. Same stage as the TV, so the TV drawing is its drawing.
  - Phone host 1200x540 @0.667: u=0.5, 0.333 px/unit (stage 640x360 px, 80 px spare left and right), tile 40 px.
- Text floors (physical px; units = px / pxPerUnit): gate marker, Plaza name, legend and locked-in text >= 12 px; Bolts numbers >= 14 px; timer digits >= 24 px; token head diameter >= 20 px. On the phone frame that means: gate pill 42 units, Plaza pill 36, legend 36, locked-in 40, Bolts numbers 46, timer digits 72 (dial radius 100). On TV and tablet the base sizes (gate 30, Plaza 24, legend 26, Bolts 40, timer 58) already pass.
- Rooms (design units, x,y,w,h):
  - Title pill top-left 48,36,640x82 (phone 720). Timer dial top-right, centre (1782,126), radius 90 (phone 110). Top centre 760..1160 x 20..110 is free for the Cog Hill name (TV).
  - Legend card bottom-left 48,780,360x150 (phone 470 wide); locked-in pill bottom-right 1440,830,420x64 (phone 460). Both sit in the empty triangles under the diamond edges, above the strip.
  - Bolts strip y=930..1040: card width (1824-16*7)/8 = 214, gap 16, N cards centred (4 or 8). Card = token r=32 at 19% of the width, Bolt icon, number right-aligned. Sorted by Bolts, leader first.
  - Board bottom vertex (910 + 8) stays above 930.

## (b) Grid (gx,gy), 13x13
- District blocks, 2x2 house tiles: Cog Hill (0..1,0..1), Candy Harbour (11..12,0..1), Pepper Park (11..12,11..12), Lantern Ridge (0..1,11..12).
- Plaza 3x3 at (5..7,5..7); fountain and star on (6,6). The 8 perimeter tiles are the 8 road ends; each road finishes on its own perimeter tile (no tile is shared). 
- Road length (rules, city_night.dart:381): 5 buildable tiles t1..t5 (index 0..4) plus the Plaza at index 5. A token that reaches the Plaza stands INSIDE it, on that road's Plaza tile. There is no Plaza-edge tile. Build 6 of 6 = arrive.
- Corner roads (index 0..4 outside, then the Plaza tile). Same stepped shape as the mockup spine, mirrored; the mockup's outermost tile (2,2) is dropped, because the rules have 5 outside tiles, not 6:
  - cog-hill: (3,2) (3,3) (4,3) (4,4) (4,5) -> Plaza (5,5)
  - candy-harbour: (9,2) (9,3) (8,3) (8,4) (8,5) -> Plaza (7,5)
  - pepper-park: (9,10) (9,9) (8,9) (8,8) (8,7) -> Plaza (7,7)
  - lantern-ridge: (3,10) (3,9) (4,9) (4,8) (4,7) -> Plaza (5,7)
- Second lanes (only seated seats 5-8), each runs beside its corner's road, 5 tiles, then ENTERS the Plaza through a side-middle tile:
  - cog-hill-lane (seat 5): (4,2) (5,2) (5,3) (5,4) (6,4) -> Plaza (6,5)
  - candy-harbour-lane (seat 6): (10,4) (9,4) (9,5) (9,6) (8,6) -> Plaza (7,6)
  - pepper-park-lane (seat 7): (8,10) (7,10) (7,9) (7,8) (6,8) -> Plaza (6,7)
  - lantern-ridge-lane (seat 8): (2,8) (3,8) (3,7) (3,6) (4,6) -> Plaza (5,6)
  - Verified by script: 40 outside road tiles all distinct and on the board, none in a district block or the Plaza, each step edge-adjacent, the 8 Plaza end tiles distinct. Lanes turn clockwise around the Plaza (north, east, south, west) so no two lanes meet.
- Seat to road (the code's assignStarts / _allStarts order; preview shows it): 1 cog-hill, 2 candy-harbour, 3 pepper-park, 4 lantern-ridge, 5 cog-hill-lane, 6 candy-harbour-lane, 7 pepper-park-lane, 8 lantern-ridge-lane. Token colour follows the seat: 1 Blue, 2 Orange, 3 Purple, 4 Teal, 5 Pink, 6 Yellow, 7 Blue + badge 7 + dashed ring, 8 Orange + badge 8 + dotted ring.
- Option B (if the owner wants the mockup's 6 outside tiles): the rules road would become 7 entries (rules change, not recommended). Default is 5.
- Gate: one per night, game 3 only, never on a kids night (rules.dart:227, board.dart placeGate). Always a broken bridge (gate_round.dart:64) on the target's NEXT unbuilt tile, index 0..4 on any road, lanes included. Not a fixed slot. The map draws the gate on whichever tile the board names; the Plaza (index 5) never carries one. Open or closed is the board-wide flag.

## (c) Colours and props (hex)
- Ink #1E1646; backdrop #241C5E with radial glow #3B2F8F at 62%; board #30297A / tray #3D3592 checker; paper #FFF6E3; cream #FFEFD0; tan #B3A285; lavender #9289D6; gold #FFD23F; good #2FCB74; bad #FF4D5E; warn #FFB020; sky #7CC8F8; water #4FB4F0; wood #E0A458 / #C98A3E.
- District colours: Cog #FF8A1F, Candy #FF5C8A, Pepper #14C8A0, Lantern #F2C200. District ground = colour mixed 62% to black; houses = colour +20% white walls, top +45% white, roof band -10% black; heights 0.5/0.38/0.62 tw x 0.6; one lamp per district (pole + disc, gold centre); gold window slits on the right wall.
- Player colours: Blue #2E9BF0, Orange #FF8A1F, Purple #A66CFF, Teal #14C8A0, Pink #FF5C8A, Yellow #F2C200; accessories ears, antenna, bow, cap, tuft, crown.
- Built tile: cream slab, dashed tan centre line, ellipse stud 20x10 in the owner's colour. Unbuilt: tray #3D3592 slab with a dashed lavender inset diamond (inset 0.09). Built = index < tilesBuilt (indices 0..4); index 0 stays dashed until the first Build though the token stands on it. Plaza tiles are always cream.
- Ink and shading: 1.4-2 ink outlines; three-band shading on tokens (highlight to 30%, base, shade from 75%); sticker shadow rgba(10,6,30,.4) under pills and cards.
- Props: 18 seeded trees (trunk ink, crown #2FCB74 r12, white glint) kept off every road and lane tile, district block and the 5x5 centre; Plaza fountain (tan ring, sky pool, paper pillar, gold 4-point star).
- Gate art (broken bridge only; potholes and ferry art dropped):
  - Closed: water tile #4FB4F0, 4 of 6 planks (planks 3 and 4 missing), red "!" sign on a pole.
  - Open: all 6 planks, paper rails on posts, green pennant.
  - Marker (4A), on any tile: tail triangle to the tile, pill 30 units (phone 42): red disc with "!" and the text "Bridge closed" on #FFD9DE; open: green dot with a tick and "Bridge open" on #D5F5E3. The pill sits 75 units above the tile and is pushed outward (away from the board centre) by half its width, so it clears the Plaza and neighbouring tokens even on a lane tile.

## (d) Tokens, labels, Bolts strip
- Token: head r=30 on the tile centre, raised 27, shadow ellipse, ring r*1.24, seat number badge bottom-right. It stands on index max(0, tilesBuilt-1); at 6 built it is inside the Plaza.
- TV and tablet name pills (26 units, fill = district colour +30% white): Cog Hill (960,66), Candy Harbour (1665,410), Lantern Ridge (255,410), Pepper Park (1235,880); "Centre Plaza" pill (24) under the fountain; gate marker as above.
- Phone host (recommended, owner confirms): only "Centre Plaza" (36 units) and the gate marker are named; district names are dropped because at 0.333 px/unit a 12 px name is 2.4 tiles wide. The 2A wish for district names then holds on TV and tablet only.
- Bolts strip as in (a). The x2 last-game marker stays with the title pill.

## (e) Reviewer checklist (tick against PNGs at 960x540@2.0, 960x600@1.333, 1200x540@0.667)
1. 13x13 iso diamond; spare bands show only backdrop; nothing clipped at any frame.
2. 4 players: 4 roads x 5 outside tiles = 20 road tiles + 4 Plaza ends; each follows (b); no lane drawn.
3. 5 players: exactly one lane (cog-hill-lane); 8 players: 4 lanes, 40 outside tiles, 8 distinct Plaza ends; no shared tile; every lane enters the Plaza (its last step is a Plaza tile).
4. 4 vs 5+: Plaza, houses and trees identical; trees never on a lane tile.
5. Plaza 3x3 with fountain and star; 4 district blocks of 2x2 houses, 1 lamp each.
6. Built tiles cream with owner-colour stud; unbuilt dashed tray; index 0 dashed until the first Build.
7. Gate: at most one, a bridge, on a road or lane tile index 0-4, never in the Plaza; closed and open art as specified; marker readable (>= 12 px physical) and not overlapping a token or the Plaza name.
8. Tokens: one per seated player in the seat's colour, accessory and number badge; 7 and 8 differ from 1 and 2 by badge and ring; head >= 20 px physical; a token with 6 built stands inside the Plaza.
9. Names: TV and tablet show 4 district names, Centre Plaza and the gate; phone shows Centre Plaza and the gate; none overlaps the HUD, the strip, a token or another name.
10. Bolts strip: N cards, centred, sorted, number >= 14 px, no overlap with the board (bottom vertex 918 < 930); timer, title, legend and locked-in pill do not overlap board tiles.
11. Colours match the hex table; seat colours match the seat-to-road table.

## (f) Code impact (m17 worktree, later batch)
- Rewrite: art/city_layout.dart (13x13 iso grid replaces spokes), art/city_painter.dart (static layer), art/city_overlay_painter.dart (built tiles, gate art and marker, tokens, labels), art/city_tokens.dart (player-colour characters), art/city_scene.dart (Bolts strip replaces the chips under the Plaza). Maybe new: art/city_grid.dart (the tables in (b)), art/city_props.dart.
- Comment fix: city_scene.dart:75 says "from index roadLength - 1 on are not drawn as built"; it should say the Plaza is index roadLength-1, is never built on, and a token standing there has arrived. `isComplete: built >= roadLength - 1` at :185 is intended and stays.
- Tests to update: test/city/art/city_frame_test.dart, city_overlay_painter_test.dart (incl. :121 "the Plaza is never drawn as built: all 6 built tiles draw 5 faces and 15 paths", which still holds with 5 drawn tiles but its numbers change with the new painter), city_painter_test.dart, city_scene_test.dart (:128 "a road is complete once every tile before its Plaza is built", still true).
- Geometry readers of CityLayout (whole-repo grep): art/city_map_view.dart:42,53,61; art/city_painter.dart:17,59; art/city_overlay_painter.dart:10,24; art/city_scene.dart:12,150,188,196,204 (tileCenter for tokens and the gate, plazaCenter for chips); tests as above. Used API: tileCenter, tileRect, districtRect, plazaCenter, tileSize, size. None outside party_host/lib/src/city/art and its tests. Rules files (board.dart, rules.dart, city_night.dart, gate_round.dart) do not change.
- Empty seats (finding): city_night.dart:_boardOf (:386-390) always creates all 8 districts (4 corners + 4 lanes) whatever the player count; only seated players get tokens (assignStarts, :30-38), and city_snapshot.dart:16 keys tilesBuilt by token roads. So the code can draw only seated lanes: the painter filters board.districts to roads that have a token (CityMapView passes snapshot.tokens). Corner roads of unseated corners (fewer than 4 players) are scenery: draw the house block and the road as unbuilt dashed tiles, no token. A late joiner who takes a lane makes it appear then (the static cache must be rebuilt, or lanes drawn in the overlay).

## Open questions (plain)
1. Keep 5 outside tiles then the Plaza (recommended, no rules change) or the mockup's 6 outside tiles (rules would change to a 7-entry road)?
2. Phone host: names only on the Plaza and gate (recommended), or all four district names too?
3. Unseated corners when fewer than 4 play: draw their road as empty dashed scenery (spec) or leave only the houses?

## Addendum (Fable review, Nov 29)
- With fewer than 4 players, all 4 corner districts and their roads are drawn dark and unbuilt (not dashed). Second lanes are drawn only for seated players 5-8.
- Late join (city_night.dart:270): a dark road must light up when a player joins mid-night.
- The gate marker still has a slight tail touch on tokens at 800x360; fix it in code and check it at the real phone-host frame. 960x600 was not rendered separately; render it in acceptance.
