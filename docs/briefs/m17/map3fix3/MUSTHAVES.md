# map3 must-haves (owner-approved; copied word for word from the driver's task; the spec is city-map-spec.md here)

Owner's words: "1 A A" (rebuild the map to the mockup; for 5+ players draw the second road next to the district's first road), "go for all fable's recommendations" (map plan approved; road = 5 tiles, then the token stands inside the Plaza; phone host shows only the Plaza name, TV and tablet show all names; 2A = tokens in each player's own colour, a Bolts strip, names on districts/Plaza/gate; 4A = a bigger, clear gate marker).

1. A tilted 2:1 iso board, 13x13, with 4 coloured corner districts (houses, trees), stepped roads of 5 tiles each, and a 3x3 Centre Plaza with fountain and star. Every road, second lanes included, ends IN the Plaza on its own perimeter tile. No shared tiles.
2. Built tiles are cream with a player stud. Unbuilt tiles are dark with a dashed inset. Use the ink outlines and toy shading from the spec colours.
3. Tokens are each player's own character (find the existing character art the app uses for players) in the player's own colour, standing on tile centres. They are not slot-colour discs.
4. A Bolts strip on the map screen showing every player's Bolts. Names: districts, "Centre Plaza", and the gate label. On the phone-host frame only the "Centre Plaza" name shows.
5. The gate is one broken bridge, on any road tile 0-4 including lanes, drawn with a bigger marker that never covers tokens. Do not draw pothole or ferry art.
6. With fewer than 4 players, all 4 corner roads are drawn dark and unbuilt. Second lanes are drawn only for seated players 5-8. A late joiner's road lights up (city_night.dart:270).
7. No rules change. Keep rules.dart roadLength 6 (5 tiles plus the Plaza), the district ids, corners, tilesBuilt and gate_round. city_scene.dart:185 isComplete is intended; fix the comment at :75. Update city_scene_test.dart:128 and city_overlay_painter_test.dart:121 as the spec says.

Scope: packages/party_host/lib/src/city/art/ and its tests. No protocol, wire or snapshot change. 60 fps on the TV box: the static layer stays cached (CityStaticCache).
Frames to keep in mind: 1200x540@0.667, 960x600@1.333, 960x540@2.0.

## map3fix3 owner decisions (quoted, Nov 29)
"1A 2A". Also: "use American English spellings. Use 'center' instead of 'centre'".
1A. The gate marker matches the approved mockup deck (claude.ai/artifact/Qesc8AcF6qow8qK9MuP3e1, panels 1 "TV map" and 4 "Gates").
- The bridge is ON-TILE art: planks k=2,3 missing, a hanging plank, and a pole with a red triangle carrying a "!" (white on #FF4D5E).
- Next to it goes a small sticker pill, a rounded rect with fill #FFD9DE, a red dot #FF4D5E, the text "Bridge closed" (and "Bridge open" with the existing open treatment) in the app font, ink #1E1646. NO tail.
- The pill sits at a FIXED anchor per (road, tile) taken from a table. Choose it so it covers no token head at TV 960x540@2.0, tablet 960x600@1.333 and phone host 1200x540@0.667. It must not jump between frames, and must not sit on roofs or the Plaza name.
- The phone host gets the same marker at phone size, readable at 12 px physical or more.
- Remove the old tail and the lift code (115 units / below-tile rule), and the stale "75" comment at city_gate.dart:48. city_gate.dart is 355 lines; keep it under 300 if possible, hard limit 380.
2A. Gate on tile 0: the road's token stays on tile 0, where it stands while nothing is built (spec line 52 unchanged). Offset the pole and "!" so they clear a standing token (token radius about 30, ring about 37).
Fixes: f-a phone Plaza name pill moves so tokens (seats 4 and 8 in phone-8p) never cover it (spec says "under the fountain": note the phone deviation). f-b phone badge digits 12 px physical or more at 800x360 physical (frame 1200x540@0.667); bigger badges must not cover the Plaza pill or the gate pill. f-c scale the TV board up to cut the large dark margin; HUD rooms (deferred to batch hud4c) stay empty. f-d American English in user-visible strings in packages/*/lib and their tests; no protocol or wire change; saved-data or protocol strings are NOT changed (list them).
Rules: no protocol, wire or snapshot change. Do not touch ui/city_stop_view.dart HUD pieces. American English in everything you write (center, color, gray). Rename identifiers only in files your job already touches, and never a public name used in other files.
