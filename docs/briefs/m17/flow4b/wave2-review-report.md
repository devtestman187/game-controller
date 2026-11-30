# flow4b wave 2 review (s4, s5, f1) — transcribed by the driver

The review worker finished but its Write of this file was refused (permission); it was not re-run. Below is its final message verbatim from flash-wave2-review.log lines 3-30.


CHECKS: none run (read-only review; no checkout, no test or analyze run). Old-code test results were not re-run.
FILES: 0 (the report is not written)

Verdict: needs Claude. Counts: must 3, should 4, could 3.

Findings:
1. must: city_stop_mount_test.dart:36 — commit f123e8c4 (s4) sets `_revealHoldMs` to 3000, which only the f1 rule gives. Under the old rule (stop_reveal_steps.dart:94 at f93b7726) p2 passes at 0, so the hold is 3900. f123e8c4 alone fails this test, and s4-report omits the file. Fix: move that change into the f1 commit.
2. must: stop_view_test.dart:57 — s4 must-have 2 (4–8 seat rows fully visible) is open: no 8-seat case and no panel-plus-banner case. The report says so.
3. must: local_shop_panel.dart:70 — f1 item 2 (Road-is-finished order) and its test are not done. The tiles-left input is missing, as f1-report says.
4. should: city_stop_panel.dart:102 — the 900 px switch has no test; stop_view_test.dart:99 hard-codes `maxWhyLines: 1`.
5. should: stop_view_test.dart:385 — the test name says "4 to 8 seats", but the cases hold only 4.
6. should: city_stop_view.dart:171 — 323 lines, over the ~300 guideline; `_SeatColumn` is a seam to split.
7. should: s4-report.md:1 — its Files list omits city_stop_mount_test.dart.
8. could: city_stop_mount_test.dart:35 — the "3 s floor" comment is wrong; there is a cap, no floor.
9. could: stop_reveal_map_test.dart:116,127,136 — three tests run the menu look only.
10. could: s5-report.md:1 — no Summary block.

Decisions to confirm: onDone timing (s5 Q1); headline ellipsis after 2 rows (gate_banner.dart:69); CityStopView now needs a bounded parent (night_scoreboard_screen.dart:161).

QUESTIONS:
1. Grant write access to docs/briefs/m17/flow4b/wave2-review-report.md so I can write the report?
2. Is the s4 must-have 2 layout decision (s4-report Q1/Q2) to be made before s4 is re-run?
3. Should the f1 local-panel item be a follow-up job that allows city_stop_panel.dart?
4. Should the mount-test hold change move into the f1 commit (history rewrite needed, or a note)?
5. Does onDone fire after the last hold or at the last frame (s5 Q1)?
---- flash usage: 29 turns, 182 s, input 44 + cache read 1164635 + cache write 80176, output 36447 tokens

