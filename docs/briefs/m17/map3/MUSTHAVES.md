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
