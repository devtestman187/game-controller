# plan1 verdicts (driver, Dec 2)
Run review has 0 must. Verified against the plan rows after f1 (47271f2b).
- C2/C3 cites and "partly" - should - fixed in f1
- C11, C15, C19 corrections - should - fixed in f1
- C4 cite, C10 wording - could - fixed in f1
- "emu1" and "the gate" undefined (plan section 6) - should - deferred: the wording is quoted from the owner's spec; owner question in the hand-back
- C20-style items: "test/systest" path, "full check" name, roles in Who column, review-rules.md severity word - could - deferred to docs/code-health.md note by main
- "greyed" vs "grayed" - invalid: code and tests use "greyed"
Wave 3 (f1 review; 0 must, 2 should, 4 could):
- C11 "The phone stays awake" names the wrong device - should - fixed in f3 (c7cf220b): Must see now says "The screen stays on while a controller is connected", the code's wording
- 2c intro (:121) allows only a systest file or "not automated yet" - should - kept: the rows use its wording; owner Dec 2: "Line 121: keep"
- C10 cites party_night.dart:66, a comment - could - fixed in f3 (c7cf220b): cite is now :69
- f1-report.md:34 cites a "13 not automated yet" count the plan lacks - could - deferred: job output, not touched
- f1-report.md:26 COMMON.md read skipped - could - deferred: job output, no effect on the plan rows
- f1-report.md:1 no Summary block - could - deferred: the f1 brief named none
Wave 4 (f2 review; 1 must, 2 should):
- C1 cites night_adapter.dart:114, past the end of the file - must - fixed in f4 (4c90bcd9): cite is now night_adapter.dart:89-93
- C9 cites the wording line, not the steady rule - should - fixed in f4 (4c90bcd9): night_director.dart:118-119 added
- C5 "banner does not cover the countdown" has no code line - should - kept as a manual check (owner Q8 A, Dec 2); plan row not edited
Wave 5 (f3 review; 0 must, 2 should, 3 could):
- C18 "landscape shop cards fit" has no cite - should - fixed in f4 (4c90bcd9): local_shop_panel_test.dart:351 cited
- f3-report.md:1 has no review-rules part A self-check - should - deferred: docs-only job, report is job output; same gap in the f4 report (wave 6)
- C11 Must see omits the host case (keep_awake.dart:35; plan :135) - could - deferred: controller wording matches the cited test; host case left for a later pass
- C13 cite :138-145 builds the HUD data, not the drawing (plan :137) - could - deferred: the cite is true for the data; the HUD widget line is not known
- 2c "partly" undefined (plan :121) - could - kept: owner Dec 2 "Line 121: keep"
Wave 6 (f4 review; 0 must, 1 should, 1 could):
- f4-report.md:21 self-check lacks review-rules A1-A6 lines - should - deferred: docs-only job, all six are "not affected"; report is job output, not touched
- C18 test cite repeated in Must see and Automated? - could - deferred: the Must see cite helps the tester and the Automated? cell needs it
