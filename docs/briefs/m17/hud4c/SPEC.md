# hud4c SPEC (mockup batch; owner rule Nov 29: "The city rush mode should feel a true party game")

Sources: mockup deck claude.ai/artifact/Qesc8AcF6qow8qK9MuP3e1, panel 3 v2 "Build stop" (function dBuildTV, values read from its canvas code); E:/AI/m17-scoping/city-map-spec.md lines 14-16 and checklist item 10 (line 67); RESUME.md "Nov 29 HUD DEFERRAL". Owner rule 4A (Nov 30, offline): look and wording come from the mockup or spec and are PROVISIONAL (listed in REPORT.md); gameplay, scoring, wire format, new packages and asset licenses stop the batch. No protocol, wire or snapshot change: MatchSnapshot.version stays 2, maxCards stays 6. The gate lift (spec:49) is provisional and untouched.

## Must-haves (verbatim)
Spec lines 14-16:
> - Rooms (design units, x,y,w,h):
>   - Title pill top-left 48,36,640x82 (phone 720). Timer dial top-right, centre (1782,126), radius 90 (phone 110). Top centre 760..1160 x 20..110 is free for the Cog Hill name (TV).
>   - Legend card bottom-left 48,780,360x150 (phone 470 wide); locked-in pill bottom-right 1440,830,420x64 (phone 460). Both sit in the empty triangles under the diamond edges, above the strip.

Checklist item 10 (spec:67): "10. Bolts strip: N cards, centred, sorted, number >= 14 px, no overlap with the board (bottom vertex 918 < 930); timer, title, legend and locked-in pill do not overlap board tiles."

Facts at the base: title pill and legend card do not exist; the timer is a plain Text in StopSeatColumn (key stopTimer); the locked-in state is a text row per seat (kept).

## Frames (renders into E:/AI/m17-scoping/hud4c-renders/, 4 and 8 seats each)
TV 960x540 @2.0 (1.0 px per stage unit); tablet 960x600 @1.333 (0.667 px/unit); phone host 1200x540 @0.667 (0.333 px/unit). The HUD lives INSIDE the map's 1920x1080 stage (CityStage.fit of the map slot, scale u = frame px per unit), so a piece is placed at stage units * u + stage origin and the board, strip and HUD always keep their relative places. Phone = the map's own test: tile width 129.5*... (cityTileDesignUnits * u * pixelRatio < cityPhoneTileMaxPx 60 physical px), same as CityMapView.

## The four pieces (units; TV and tablet | phone host)
Common look (mockup): fill paper #FFF6E3 (CityPalette.paper), ink outline #1E1646 4 units (floor 1 physical px), sticker shadow CityPalette.shadow rgba(10,6,30,.4) dropped 4 units (the map's _stickerDropUnits; the mockup used 5-6, changed so the legend's shadow stays above the strip, y 930). Font Fredoka 600 (ToyType.frame.button family), ink. Every text floors at 12 physical px (digits 24): units = max(base, floorPx / (u * pixelRatio)).
1. Title pill: rect (48,36) 640x82 | 720x82, radius 41. Text "Build stop \u00b7 game {g} of {n}" (g = the stop's game number, n = the night's games = CityRules.nightGames), centered, 38 units (phone: floored, about 38), one line, scaled down to fit the pill minus 32 units padding. Key `cityHudTitle`.
2. Timer dial: center (1782,126). Outer disc radius 90 | 110 (paper, ink outline 5*r/90, shadow). Track ring radius 54*r/90 stroke 30*r/90 in CityPalette.tray; progress arc in CityPalette.good from 12 o'clock clockwise, sweep = 360 deg * secondsLeft/totalSeconds, round caps. Digits "{secondsLeft}" centered (+2 units down), 58 | 72 units. Key `stopTimer` on the digits Text (replaces the "12 s left" Text of StopSeatColumn). totalSeconds: the stop's real duration from the stop code if one exists, else 20; the code has stopDuration 30 s (stop_controller.dart:19) and gatePickDuration for a gate pick, which the panel passes. During the reveal (reveal != null) the dial shows "0" and an empty ring. (A "Time is up" caption under the dial was built, then dropped in f4: with real fonts it met two gate markers; the reveal rows already say it. Provisional.)
3. Legend card: rect (48,784) 360x146 (phone 380x146 after f5; spec 470; the top moves 4 down so a gate marker clears it, 380 so the Plaza pill clears it), radius 24. Two rows, vertical centers at card top + 48 and + 102, text left at card left + 110, Fredoka 600 26 | 36 units, ink: "Built road" and "Not built yet". Left of each row an iso tile diamond 64 wide x 32 tall (units) at card left + 22: built = cream slab (CityPalette.cream, side faces 30% and 46% darker, 4 units thick), dashed tan (CityPalette.tan) centre line, an ellipse stud 11x5.5 in the seat-2 player color (mockup uses PCOL[1]); unbuilt = tray slab with a dashed lavender (CityPalette.lavender) inset diamond (inset 0.18 of the way to the center, as built; the spec said 0.09). Key `cityHudLegend`; row texts keyed `cityHudLegendBuilt`, `cityHudLegendUnbuilt`.
4. Locked-in pill: rect (1440,830) 420x64 | (1400,830) 460x64 (right edge 1860 both), radius 32. Text "{k} of {m} locked in" (k = seats locked, m = seats), 32 | 40 units, centered, scaled down to fit. Key `cityHudLocked`. Shown only while the pick is open; hidden once reveal != null (provisional).
Deviation from the mockup (spec wins): the mockup centers the locked-in pill at the bottom and puts the legend at y 930 under the board; spec rooms are used.

## Alongside the rest
- flow4b's gate banner is in the layout ABOVE the map column (CityStopView._leftOf); the map slot gets shorter and the stage (HUD included) scales down with it. The HUD is clipped to the stage and never overlaps the banner by construction.
- The compact seat rows (StopSeatColumn) stay as they are minus the timer line: the timer Text is removed (the dial is the timer; heightPx and the column shrink by it). The per-seat "locked in" row text stays (it says WHO); the pill says how many. Provisional.
- The reveal: StopRevealMap is wrapped like CityMapView (same stage); the dial shows 0 and "Time is up", the locked-in pill is hidden, title unchanged.
- Phone Plaza name pill: at phone width the legend (48..518) collides with the Plaza pill (center 580,890, about 436..724). The pill stays at (672,890) and the phone legend is 380 wide instead of 470 (f5) (provisional deviation; map pill keeps clear of tokens and of the board edge, checked by tests).
- Overlap rules (tests, checklist 10): no HUD rect meets a board tile diamond (all 13x13 cells), the Bolts strip (y >= 930), a name pill or a gate marker pill, at the 3 frames and 4 and 8 seats; HUD rects stay inside the stage; the 4 rects do not meet each other.

## Provisional picks (go to REPORT.md): shadow drop 4; legend row positions and tile size; "Build stop \u00b7 game g of n" text kept for the reveal; dial 0 and "Time is up" caption in the reveal; pill hidden in the reveal; phone legend card 380 wide instead of the spec 470 (f5; was 420) (DEVIATION, owner call: with Fredoka the Plaza pill is ~390 units wide and no spot beside or above the legend clears the board edge and the gate markers; the pill stays at x 672); totalSeconds from stopDuration (30 s, not the mockup 20); per-seat locked-in text rows kept.

## Side-by-side acceptance
Independent Sonnet reviewer, no browser tools, writes E:/AI/m17-scoping/hud4c-sidebyside.md: per piece (title, dial, legend, locked-in pill) and checklist 10: PASS / MINOR / FAIL with a one-line reason, comparing E:/AI/m17-scoping/hud4c-renders/*.png with this SPEC and the mockup code values above.
