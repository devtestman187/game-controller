/// The City Rush readability known failures, shared by readability_test.dart (phone sizes) and readability_tv_test.dart
/// (TV sizes). Each file takes the keys of its own sizes (the second part of a key, `screen|size|text`).
///
/// NOT COVERED (also in the table's header): the HUD at a real phone pixel ratio (the pictures run at ratio 1); canvas text
/// other than the pills and Bolts numbers (the gate marker, the plan chip, the opening's name tags).
const notCovered = <String>[
  'canvas text other than place pills and Bolts strip numbers (gate marker, plan chip, opening name tags)',
  'phone pixel ratio above 1 (the pictures run at ratio 1)',
];

/// Exact keys (screen|size|text) of the rows that fail today.
const knownFailures = <String>{
  'stop-last-round-banner|1280x800|Last round: double points!',
  'stop-last-round-banner|1920x1080|Last round: double points!',
  // s2c exposed: the second and later copies of a text that fail (each copy is its own row now; `|#n` is copy n).
  // The big countdown digit stands over the Center Plaza pill (centered on the map; the pill is not to be changed).
  'stop-countdown|1280x800|5|#2',
  'stop-countdown|1280x800|5|#3',
  'stop-countdown|1920x1080|5|#2',
  'stop-countdown|1920x1080|5|#3',
  // Eight seats (stop-rail-8) keep their old sizes: the corner lines stand under the Pepper Park pill (known layout call).
  'stop-rail-8|1280x800|1',
  'stop-rail-8|1280x800|Mia',
  'stop-rail-8|1280x800|5 to go',
  'stop-rail-8|1280x800|4',
  'stop-rail-8|1280x800|2',
  'stop-rail-8|1280x800|Maximilian',
  'stop-rail-8|1280x800|5 to go|#2',
  'stop-rail-8|1280x800|0',
  'stop-rail-8|1280x800|2|#2',
  'stop-rail-8|1280x800|Ava',
  'stop-rail-8|1280x800|5 to go|#3',
  'stop-rail-8|1280x800|0|#2',
  'stop-rail-8|1280x800|2|#3',
  'stop-rail-8|1280x800|Leo',
  'stop-rail-8|1280x800|5 to go|#4',
  'stop-rail-8|1280x800|0|#3',
  'stop-rail-8|1280x800|2|#4',
  'stop-rail-8|1280x800|Zed',
  'stop-rail-8|1280x800|5 to go|#5',
  'stop-rail-8|1280x800|0|#4',
  'stop-rail-8|1280x800|2|#5',
  'stop-rail-8|1280x800|Kim',
  'stop-rail-8|1280x800|5 to go|#6',
  'stop-rail-8|1280x800|0|#5',
  'stop-rail-8|1280x800|2|#6',
  'stop-rail-8|1280x800|Ivy',
  'stop-rail-8|1280x800|5 to go|#7',
  'stop-rail-8|1280x800|0|#6',
  'stop-rail-8|1280x800|2|#7',
  'stop-rail-8|1280x800|Tess',
  'stop-rail-8|1280x800|5 to go|#8',
  'stop-rail-8|1280x800|0|#7',
  // 4b exposed: the map's canvas texts (place pills, Bolts numbers) are measured now, and what they overlap shows too.
  'stop-countdown|1280x800|Center Plaza',
  'stop-countdown|1920x1080|Center Plaza',
  // 4b exposed, not fixable by size: the TV and tablet Center Plaza pill is 15.5 stage units (12 to 15.5 px, floor 16 and 21.6).
  'home-shuffle|1280x800|Center Plaza',
  'home-shuffle|1920x1080|Center Plaza',
  'home-picker|1280x800|Center Plaza',
  'home-picker|1920x1080|Center Plaza',
  'home-8|1280x800|Center Plaza',
  'home-8|1920x1080|Center Plaza',
  'home-final|1280x800|Center Plaza',
  'home-final|1920x1080|Center Plaza',
  'stop-rail-4|1280x800|Center Plaza',
  'stop-rail-4|1920x1080|Center Plaza',
  'stop-rail-8|1280x800|Center Plaza',
  'stop-rail-8|1920x1080|Center Plaza',
  'stop-no-seat|1280x800|Center Plaza',
  'stop-no-seat|1920x1080|Center Plaza',
  'stop-token-tap|1280x800|Center Plaza',
  'stop-token-tap|1920x1080|Center Plaza',
  'stop-gate-tap|1280x800|Center Plaza',
  'stop-gate-tap|1920x1080|Center Plaza',
  'stop-last-round-banner|1280x800|Center Plaza',
  'stop-last-round-banner|1920x1080|Center Plaza',
  // Held by city_stop_gate_pick_test: at 1920x1080 the banner is one row (maxLines 1) in the left column; the headline
  // measures 56.0 px and the why line 44.0 px, both cut to one row ("clipped"), and a box wide enough for them would
  // meet the road (maphome_tv_test MH5 holds the banner clear of tiles).
  'stop-banner-gate-pick|1920x1080|Mia picks a bridge to close!',
  'stop-banner-gate-pick|1920x1080|Mia won game 3. A closed bridge stops one player\'s road.',
  'stop-banner-gate-pick|1280x800|Center Plaza',
  'stop-banner-gate-pick|1920x1080|Center Plaza',
  'reveal-gate-opened-4|1280x800|Center Plaza',
  'reveal-gate-opened-4|1920x1080|Center Plaza',
  'reveal-gate-closed-8|1280x800|Center Plaza',
  'reveal-gate-closed-8|1920x1080|Center Plaza',
  'map-strip-4|1280x800|Center Plaza',
  'map-strip-4|1920x1080|Center Plaza',
  'map-strip-8|1280x800|Center Plaza',
  'map-strip-8|1920x1080|Center Plaza',
  'final-4|1280x800|Center Plaza',
  'final-4|1920x1080|Center Plaza',
  'final-8|1280x800|Center Plaza',
  'final-8|1920x1080|Center Plaza',
};
