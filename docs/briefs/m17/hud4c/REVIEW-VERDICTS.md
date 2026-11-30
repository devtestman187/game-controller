# Verdicts on REVIEW.md (run review of waves a, m)
- 1 test checks only the center - must - f1 (clearance via Fredoka half width 144 units)
- 2 comment on the pill center - should - f1
- 3 pill center unverified on Fredoka - should - hud4c renders and the side-by-side decide (provisional, REPORT.md)
- 4 m-report/commit say "not yet green" - trivial - noted in REPORT.md (commit d0ceadd4 subject is stale; history is not rewritten)
- 5 seven parameters - should - f1 (CityHudInfo)
- 6 widget-returning helper - should - f1 (_HudPieces)
- 7 pixel ratio copy - minor - code-health
- 8 duplicate text style - minor - code-health
- 9 two public widgets in one file - should - f2
- 10 bare 0.5 - should - f2
- 11 duplicate constants - minor - code-health
- 12 two stopTimer keys - should - b (the column loses its timer in the job that mounts the HUD)
- 13 no ring test - should - f2
- 14 tile painter length - could - f2
- 15 caption position unchecked - could - code-health
- 16 test in the slot, not the frame - could - b (city_hud_mount_test.dart)
Owner questions of REVIEW.md: 1 and 2 answered by the renders (provisional 672); 3 inset 0.18 kept (provisional); 4 not needed; 5 yes (b); 6 yes (b).

# Wave 2 and 3 review (f1 f2 b)
- w2 must: pill test never uses the width - must - f3 (real-font test, new file)
- w2 must: comment claims a Fredoka measurement - must - f3 (comment rewritten)
- w2 must: ring tests pass on the old code - invalid - f2 declared tests-first: exempt up front (the painter was not changed; the tests pin behavior added in wave 1)
- w2 should: _minOutlinePx copied three times - minor - code-health
- w2 should: f2-report says four files - trivial - not corrected (report text only)
- w3 must: caption skipped in the gate-marker check - must - f3 (real-font check of all HUD rects incl. caption)
- w3 should: guessed 0.6 marker width - should - f3 (measured with real fonts)
- w3 should: revealed runs use the static map - should - covered by the flow4b rig's reveal PNGs (HUD over StopRevealMap) and r's renders; code-health note
- w3 should: stop_view_test checks only the dial's center - minor - code-health
- w3 should: literal defaults, 13 parameters in CityStopView - minor - code-health (a value object would touch every CityStopView test)
- w3 should: CityStopView dartdoc says the timer reads "Time is up" - trivial - code-health
- w3 should: long _gateMarkers line - trivial - dart format at the end
- w3 should: b-report has no Summary - minor - noted

# Wave 4 review (f3 r)
- must: all three real-font tests skipped - must - f4 (the clashes are fixed: caption dropped, phone Plaza pill moved above the legend; skips removed)
- must: r-report and f3-report lack the six self-check lines - minor - noted in REPORT.md (no behavior; reports are worker text)
- Clashes found by f3 (Fredoka): phone Plaza pill 131 px wide meets the legend card by 9.7 px; two gate markers meet the Time is up caption. Decision (4A, provisional): drop the caption (the reveal rows already say it), move the pill to (296,736).

# Wave 5 review (f4, committed a77b4972)
- must: pill still (672,890), f4-report says moved - invalid as a code finding - the hand-fix (run.log HAND-FIX f4) reverted the move on purpose; f4-report.md is stale (worker text); REPORT.md states the final facts
- must: phone legend 420 not 470 - owner question (SPEC "Provisional picks", DEVIATION) - kept; listed in REPORT.md and the hand-back
- must: f4-report lacks self-check lines - minor - noted
