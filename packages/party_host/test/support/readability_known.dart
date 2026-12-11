/// The City Rush readability known failures, shared by readability_test.dart (phone sizes) and readability_tv_test.dart
/// (TV sizes). Each file takes the keys of its own sizes (the second part of a key, `screen|size|text`).
///
/// NOT COVERED (also in the table's header): the HUD at a real phone pixel ratio (the pictures run at ratio 1); canvas text
/// other than the pills and Bolts numbers (the gate marker, the plan chip, the opening's name tags).
const notCovered = <String>[
  'canvas text other than place pills and Bolts strip numbers (gate marker, plan chip, opening name tags)',
  'phone pixel ratio above 1 (the pictures run at ratio 1)',
];

/// Exact keys (screen|size|text) of the rows that fail today. Every key has a reason comment (R5): the guard test or
/// pill that holds it, and its measured size from the TV table (px vs floor).
const knownFailures = <String>{
  // The City Rush last-game banner (NightLastRoundBanner with cityRush, F2): one line scaled down to fit the chip's 62-unit
  // box in map_home_header.dart. Taller room would push the results banner down (held by maphome_tv_test's clear-of-lines
  // checks, R2), so the size stays listed for main's layout call.
  'stop-last-round-banner|1280x800|Last game: double Bolts!', // 15.8 px vs 20.0, 1 line
  'stop-last-round-banner|1920x1080|Last game: double Bolts!', // 23.7 px vs 27.0, 1 line
  // s2c exposed: the second and later copies of a text that fail (each copy is its own row now; `|#n` is copy n).
  // The big countdown digit stands over the Center Plaza pill (centered on the map; the pill is not to be changed).
  'stop-countdown|1280x800|5|#2', // overlap: digit over the Center Plaza pill; 290.1 px, held by city_overlay_painter_test
  'stop-countdown|1280x800|5|#3', // overlap: digit over the Center Plaza pill; 290.1 px, held by city_overlay_painter_test
  'stop-countdown|1920x1080|5|#2', // overlap: digit over the Center Plaza pill; 377.4 px vs 27.0, same pill
  'stop-countdown|1920x1080|5|#3', // overlap: digit over the Center Plaza pill; 377.4 px vs 27.0, same pill
  // Eight seats (stop-rail-8) at 1280x800: P2 (fd14e684) moved the corner lines clear of the Pepper Park pill, so these
  // rows are size misses only. Each is 19.8 px vs 20.0 floor, 1 line; no guard test holds the size.
  'stop-rail-8|1280x800|1', // 19.8 px vs 20.0
  'stop-rail-8|1280x800|Mia', // 19.8 px vs 20.0
  'stop-rail-8|1280x800|5 to go', // 19.8 px vs 20.0
  'stop-rail-8|1280x800|4', // 19.8 px vs 20.0
  'stop-rail-8|1280x800|2', // 19.8 px vs 20.0
  'stop-rail-8|1280x800|Maximilian', // 19.8 px vs 20.0
  'stop-rail-8|1280x800|5 to go|#2', // 19.8 px vs 20.0
  'stop-rail-8|1280x800|0', // 19.8 px vs 20.0
  'stop-rail-8|1280x800|2|#2', // 19.8 px vs 20.0
  'stop-rail-8|1280x800|Ava', // 19.8 px vs 20.0
  'stop-rail-8|1280x800|5 to go|#3', // 19.8 px vs 20.0
  'stop-rail-8|1280x800|0|#2', // 19.8 px vs 20.0
  'stop-rail-8|1280x800|2|#3', // 19.8 px vs 20.0
  'stop-rail-8|1280x800|Leo', // 19.8 px vs 20.0
  'stop-rail-8|1280x800|5 to go|#4', // 19.8 px vs 20.0
  'stop-rail-8|1280x800|0|#3', // 19.8 px vs 20.0
  'stop-rail-8|1280x800|2|#4', // 19.8 px vs 20.0
  'stop-rail-8|1280x800|Zed', // 19.8 px vs 20.0
  'stop-rail-8|1280x800|5 to go|#5', // 19.8 px vs 20.0
  'stop-rail-8|1280x800|0|#4', // 19.8 px vs 20.0
  'stop-rail-8|1280x800|2|#5', // 19.8 px vs 20.0
  'stop-rail-8|1280x800|Kim', // 19.8 px vs 20.0
  'stop-rail-8|1280x800|5 to go|#6', // 19.8 px vs 20.0
  'stop-rail-8|1280x800|0|#5', // 19.8 px vs 20.0
  'stop-rail-8|1280x800|2|#6', // 19.8 px vs 20.0
  'stop-rail-8|1280x800|Ivy', // 19.8 px vs 20.0
  'stop-rail-8|1280x800|5 to go|#7', // 19.8 px vs 20.0
  'stop-rail-8|1280x800|0|#6', // 19.8 px vs 20.0
  'stop-rail-8|1280x800|2|#7', // 19.8 px vs 20.0
  'stop-rail-8|1280x800|Tess', // 19.8 px vs 20.0
  'stop-rail-8|1280x800|5 to go|#8', // 19.8 px vs 20.0
  'stop-rail-8|1280x800|0|#7', // 19.8 px vs 20.0
  // 4b exposed: the map's canvas texts (place pills, Bolts numbers) are measured now, and what they overlap shows too.
  // The Center Plaza pill is held by city_overlay_painter_test's width cap (`_maxPlazaPillUnits` 210, pill 15.5 units);
  // growing it to the floor would break that cap, and a gain under 1 px is not made (P1). Sizes are the TV table's px vs floor.
  'stop-countdown|1280x800|Center Plaza', // 12.0 px vs 16.0; also the digit overlap above
  'stop-countdown|1920x1080|Center Plaza', // 13.6 px vs 21.6; also the digit overlap above
  // 4b exposed, not fixable by size: the TV and tablet Center Plaza pill is 15.5 stage units (12 to 15.5 px, floor 16 and 21.6).
  'home-shuffle|1280x800|Center Plaza', // 12.0 px vs 16.0, held by city_overlay_painter_test width cap
  'home-shuffle|1920x1080|Center Plaza', // 15.5 px vs 21.6, held by city_overlay_painter_test width cap
  'home-picker|1280x800|Center Plaza', // 12.0 px vs 16.0, held by city_overlay_painter_test width cap
  'home-picker|1920x1080|Center Plaza', // 15.5 px vs 21.6, held by city_overlay_painter_test width cap
  'home-8|1280x800|Center Plaza', // 12.0 px vs 16.0, held by city_overlay_painter_test width cap
  'home-8|1920x1080|Center Plaza', // 15.5 px vs 21.6, held by city_overlay_painter_test width cap
  'home-final|1280x800|Center Plaza', // 12.0 px vs 16.0, held by city_overlay_painter_test width cap
  'home-final|1920x1080|Center Plaza', // 15.5 px vs 21.6, held by city_overlay_painter_test width cap
  'stop-rail-4|1280x800|Center Plaza', // 12.0 px vs 16.0, held by city_overlay_painter_test width cap
  'stop-rail-4|1920x1080|Center Plaza', // 13.6 px vs 21.6, held by city_overlay_painter_test width cap
  'stop-rail-8|1280x800|Center Plaza', // 12.0 px vs 16.0, held by city_overlay_painter_test width cap
  'stop-rail-8|1920x1080|Center Plaza', // 13.6 px vs 21.6, held by city_overlay_painter_test width cap
  'stop-no-seat|1280x800|Center Plaza', // 12.0 px vs 16.0, held by city_overlay_painter_test width cap
  'stop-no-seat|1920x1080|Center Plaza', // 15.5 px vs 21.6, held by city_overlay_painter_test width cap
  'stop-token-tap|1280x800|Center Plaza', // 12.0 px vs 16.0, held by city_overlay_painter_test width cap
  'stop-token-tap|1920x1080|Center Plaza', // 13.6 px vs 21.6, held by city_overlay_painter_test width cap
  'stop-gate-tap|1280x800|Center Plaza', // 12.0 px vs 16.0, held by city_overlay_painter_test width cap
  'stop-gate-tap|1920x1080|Center Plaza', // 13.6 px vs 21.6, held by city_overlay_painter_test width cap
  'stop-last-round-banner|1280x800|Center Plaza', // 12.0 px vs 16.0, held by city_overlay_painter_test width cap
  'stop-last-round-banner|1920x1080|Center Plaza', // 13.6 px vs 21.6, held by city_overlay_painter_test width cap
  // Held by city_stop_gate_pick_test: at 1920x1080 the banner is one row (maxLines 1) in the left column; the headline
  // measures 56.0 px and the why line 44.0 px, both cut to one row ("clipped"), and a box wide enough for them would
  // meet the road (maphome_tv_test MH5 holds the banner clear of tiles).
  // The one-row banner (left column under 900 px) shrinks to fit its box in gate_banner.dart (_FitOneRow), never under the 27 px
  // floor. Both rows still end in an ellipsis: the headline's width does not scale exactly with its size, and the why line
  // sits at the floor and does not fit one row at 27 px (needs shorter words: owner's call).
  'stop-banner-gate-pick|1920x1080|Mia picks a bridge to close!', // 29.1 px vs 27.0, 1 line (clipped)
  'stop-banner-gate-pick|1920x1080|Mia won game 3. A closed bridge stops one player\'s road.', // 27.0 px vs 27.0, 1 line (clipped at the floor)
  'stop-banner-gate-pick|1280x800|Center Plaza', // 12.0 px vs 16.0, held by city_overlay_painter_test width cap
  'stop-banner-gate-pick|1920x1080|Center Plaza', // 13.6 px vs 21.6, held by city_overlay_painter_test width cap
  'reveal-gate-opened-4|1280x800|Center Plaza', // 12.0 px vs 16.0, held by city_overlay_painter_test width cap
  'reveal-gate-opened-4|1920x1080|Center Plaza', // 15.5 px vs 21.6, held by city_overlay_painter_test width cap
  'reveal-gate-closed-8|1280x800|Center Plaza', // 12.0 px vs 16.0, held by city_overlay_painter_test width cap
  'reveal-gate-closed-8|1920x1080|Center Plaza', // 15.5 px vs 21.6, held by city_overlay_painter_test width cap
  'map-strip-4|1280x800|Center Plaza', // 12.0 px vs 16.0, held by city_overlay_painter_test width cap
  'map-strip-4|1920x1080|Center Plaza', // 15.5 px vs 21.6, held by city_overlay_painter_test width cap
  'map-strip-8|1280x800|Center Plaza', // 12.0 px vs 16.0, held by city_overlay_painter_test width cap
  'map-strip-8|1920x1080|Center Plaza', // 15.5 px vs 21.6, held by city_overlay_painter_test width cap
  'final-4|1280x800|Center Plaza', // 12.0 px vs 16.0, held by city_overlay_painter_test width cap
  'final-4|1920x1080|Center Plaza', // 15.5 px vs 21.6, held by city_overlay_painter_test width cap
  'final-8|1280x800|Center Plaza', // 12.0 px vs 16.0, held by city_overlay_painter_test width cap
  'final-8|1920x1080|Center Plaza', // 15.5 px vs 21.6, held by city_overlay_painter_test width cap
};
