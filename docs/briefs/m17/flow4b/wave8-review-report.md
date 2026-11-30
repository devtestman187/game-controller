## Summary

small fixes
- Counts: must 0, should 3, could 3.
- Top three:
  1. The test name at line 311 still says it fails only on a banner overlap or a seat out of view; it now also fails on exceptions, the pill dot and the poor shop.
  2. The blank-frame check at line 239 fails before overlap.txt is written (line 241), so a blank frame that also overflowed loses overlap.txt, against brief item 1.
  3. The rig draws the shop and the reveal only under the TV look (line 87); the rule for look-sized widgets asks for the menu look too, and the report's self-check line 6 says only "TV look only".

## Findings

- **should** packages/party_host/test/city/flow4b_render_test.dart:311 The test name lists only the banner overlap and the seat check, but the test now also fails on a raised exception, the pill dot color, the pill after the reveal and the poor shop → rename it to state all the rules it checks (G9).
- **should** packages/party_host/test/city/flow4b_render_test.dart:239 The blank check runs before `_writeOverlap` (line 241) and before `expect(raised, isNull)` (line 242), so a blank frame fails the test without writing overlap.txt, against brief item 1 ("write the PNG and overlap.txt first, then fail") → move the blank expect after `_writeOverlap`, or note it in `_notes` and let the write and the raised check run first.
- **should** packages/party_host/test/city/flow4b_render_test.dart:87 `_pump` always uses `HostLook.tv`, so the shop cards (look-sized) and the reveal are checked only under the TV look; review-rules A6 asks for the menu look too, and the report's self-check line 6 does not name this as a gap → pump the shop frames under the menu look too (all-looks helper), or write the gap in the report's self-check.
- **could** packages/party_host/test/city/flow4b_render_test.dart:98 `_mountStop` runs about 55 lines, over the guideline's about-40 function length; the job added four of them → split the poor-shop setup (lines 141-142) into a named helper taking the Bolts state.
- **could** packages/party_host/test/city/flow4b_render_test.dart:296 The poor-shop check asserts Bolts below `rules.tileCost` but the report prints neither number (report line 12 says the Bolts value is "not printed"); G9 asks every computed expectation value to be reported → add the two values (Bolts 0 and the tile cost) to the report.
- **could** packages/party_host/test/city/flow4b_render_test.dart:33 `_defaultRenderDir` is a hard-coded `E:/` path. It predates this job (not in the diff), so it is noted, not charged to f7 → leave for the owner, or move to a settings-style constant when touched.

## Decisions to confirm

- `colorOf` (line 195) maps a player id to its color with `_names.keys.toList().indexOf(id) + 1`, not with the player's `number`. The brief asked for the way the real panel does it; the report does not say what the real panel uses. It works only because `_names` is ordered p1..p3 → confirm the panel's rule, or pass the number in.
- The pill dot check (line 269) hard-codes player 1 as the passer. That is right for the `_steps` fixture (p1 passes p2) but would not follow a fixture change → accept, or take the passer from `_steps`.
- File names (lines 333-335): the three frames keep the `-host` stem (`shop-tv-host`, `shop-tv-host-poor`, and so on). Brief item 2 wrote `shop-<frame>-poor.png`. The report describes the stem as `shop-<frame>-host`, so the change is stated, but it is not in its Decisions → confirm the names the owner will look for.
- `_lines` (line 218) is now a top-level mutable list cleared inside the test (line 316). Same pattern as `_notes`; it is fine for one test in the file, but it would leak if a second test were added → accept for now.

## Could not check

- The test result: I did not run the test (rule: change nothing). The run log has `f7 finished: result 0` (run.log line 497); the report's `mine.sh` line is not in the log, so the pass is taken from the exit code only.
- The brief cites "run-findings.md (must 1, must 2, should 3)". run-findings.md has eight lines and none is numbered like that; its only `tests-first` entries are for `city_stop_mount_screen_test.dart`, not this job. So no run-findings finding applies to f7.
- The real panel's color rule (`StopRevealMap`, `stop_reveal_map.dart`) was not read beyond its `colorOf` use (line 105, 143); the pill's `BoxDecoration` shape is checked only by grep.
- That f8, f9 and f10 are in this worktree: the git log shows 600dbcc0, 39c11d85 and cfc704a5 before f7, so yes; the test's pass with them was not run.
- Reviewing for kid-safe text (rule B8) and the per-frame budget: not applicable, a test-only change.
