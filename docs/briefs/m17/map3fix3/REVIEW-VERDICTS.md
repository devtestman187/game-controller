scale1 report Summary missing - trivial - accepted (checks green, report is complete)
wave1 review: 1 known covers in city_gate_test.dart - must - closed by gate1 (rewrites that test, no known-cover list; head1 is the strict check)
wave1 review: 2 outline test passes on old board - must - fixed by hand (expect cityTileUnits > 120)
wave1 review: 3 stale Plaza box in city_gate_test.dart - should - gate1 rewrites it
wave1 review: 4 lamp comment "across" - trivial - fixed by hand
wave1 review: 5 part A self-check - invalid - painter art, no kept state or pause interplay
wave1 review: 6 British words in comments/private names of touched tests - minor - code-health, mop-up at the end (public names like centreOf stay, listed in REPORT)
wave1 review: 7 outline test one more size - minor - code-health
gate1 report no Summary - trivial - accepted
wave3 review: 1 deleted previous-tile and Plaza checks - must - closed by head1 (strict test covers both, with the real table)
wave3 review: 2 part A self-check - invalid - painter art, no kept state
wave3 review: 3 sign points copy of the pole - should - f1
wave3 review: 4 hanging plank a sliver - should - f1
wave3 review: 5 no probe for sign or plank - should - f1
wave3 review: 6 head test models the tail - should - head1
wave3 review: 7 centre spelling in gate test - should - f1
wave3 review: 8 report lacks computed values - minor - code-health
wave3 review: 9-15 could items (public test hook, constants copies, probes) - minor - code-health
f1/anchors1 report no Summary - trivial - accepted
wave4 review: part A self-check missing (anchors1, f1) - invalid - painter art/test generator, no kept state
wave4 review: no-op generator test, generator overwrites report, drop check on mirror constants, split branch untested - minor - code-health (deferred in REPORT)
wave5 review: 1 tests-first not proved in report - invalid - runner phase tests-first passed (run.log 16:01:40-16:01:56); proof is run.log
wave5 review: 2 over-300 count 7 vs 8 (cog-hill 2 at 309) - trivial - REPORT.md lists 8
wave5 review: 3 hanging plank ignores side - minor - code-health, REPORT open item (visual, owner judges from PNGs)
wave5 review: 4 replay shares search helpers; 5 pill font; 6 side test mirrors rule - minor - code-health (deferred)
wave5 review: 7 colourGap/"colour" in touched test - minor - code-health, British identifier list in REPORT
wave5 review: could items - minor - code-health
run review: S1 lamp radius wording, S2 _plazaName, S3 Centre Plaza spelling - trivial - fixed by hand fe65f64a
run review: S4 roadId into _paintBridge (delete _signSideOn) - minor - code-health
run review: S5 city_gate_test.dart 483 lines (limit 500) - minor - code-health
run review: S6 menu look for gate size tests (A6) - minor - code-health, REPORT open item
run review: S7 head1 PNG list - trivial - list in REPORT.md (30 PNGs checked, sizes 118 KB-573 KB)
run review: could items - minor - code-health
