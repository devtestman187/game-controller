/// The City Rush readability known failures, shared by readability_test.dart (phone sizes) and readability_tv_test.dart
/// (TV sizes). Each file takes the keys of its own sizes (the second part of a key, `screen|size|text`).
///
/// NOT COVERED (also in the table's header): the HUD at a real phone pixel ratio (the pictures run at ratio 1); canvas text
/// other than the pills and Bolts strip numbers (the gate marker, the plan chip, the opening name tags).
const notCovered = <String>[
  'canvas text other than place pills and Bolts strip numbers (gate marker, plan chip, opening name tags)',
  'phone pixel ratio above 1 (the pictures run at ratio 1)',
];

/// Exact keys (screen|size|text) of the rows that fail today. Every key has a reason comment (R5): the guard test or
/// pill that holds it, and its measured size from the TV table (px vs floor).
///
/// M6 (Dec 10): the "Center Plaza" pill is no longer drawn on the map, so its keys, the countdown digit's overlap with
/// it, and the two gate-pick banner keys (no longer failing at 1920x1080 in the TV probe) are gone from this list. The
/// list may only shrink.
const knownFailures = <String>{};
