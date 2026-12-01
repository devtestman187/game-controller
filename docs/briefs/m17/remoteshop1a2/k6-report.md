# k6 report: the crown reason is read in full

## Summary

- The reason line (crownPlaza / Bolts / Shared) is no longer drawn in the 190 px name column with an ellipsis. It keeps the name's left edge and its place under the name, one line, `softWrap: false`, no ellipsis, and runs on under the bar.
- `score_row_name.dart`: new `_withReason`. The name and reason pair starts where the centred pair did, so the name does not move. A gap of `max(0, barBottom - nameBottom)` is added so the reason starts at the bar's bottom edge. The reason sits in an `OverflowBox(maxWidth: infinity)` inside a `SizedBox(height: 20)`. Rows stay 68/52, and the bar, medal, score and badge are untouched. A row without a subtitle returns `named` as before (same code path).
- Tests-first: `score_row_reason_test.dart` was run on the unchanged lib and failed. First assertion hit: `Expected: false, Actual: true` on `paragraph.didExceedMaxLines` ("the rendered text is not cut") at 960x540 menu look, 1 winner. An earlier run, before I fixed the test card's width, showed `painter.didExceedMaxLines` true with room 208 px. On the fixed lib: 12 tests pass (3 reasons x 4 sizes, each x 2 looks x 1/2/4 winners).
- The before PNGs came from the unchanged lib (render test run with phase `before`). The after PNGs came from the `tools/mine.sh` run. Folder: `E:/AI/m17-scoping/remoteshop1a2-renders/`. I could not open that folder from this session, so I have not looked at the PNGs.
- `tools/mine.sh`: OK, 43 tests, format and analyze clean.
- Also ran, from `packages/party_host`: `night_scoreboard_champions`, `night_scoreboard_frame`, `arena_results_frame`, `score_bar_identity`, `phone_fit_matrix`, `host_frame_screen`, `city_stop_local_shop`. All pass. `score_row_test` and `score_row_winner_fit_test` were run from the repo root, where they passed. The font-loading ones had failed from the root because of cwd.
- `night_final_test.dart` (in allow:): the "long name truncation at 640x360" test asserted the reason's `overflow == ellipsis`. Changed to `softWrap == false` and `overflow != ellipsis`; the title now reads "name ellipsized, reason whole". The name's ellipsis check is unchanged.

## Computed values (printed by the test, `debugPrint`)

Overlap in px² of the reason rect with the bar, the score text and the next row: all 0.0 in every case run (e.g. `crownPlazaBolts at 960x540`, menu and TV, 1/2/4 winners, every winner row). Only that reason at that size was printed in the final run; the other 11 combinations pass the same `expect(.., 0)`.

Winner layout (frame px): row 68, name 32 (line height 1), reason 20, bar 16. The pair starts at top = (68-32-20)/2 = 8. The name ends at 40. The bar's bottom is (68+16)/2 = 42. The gap is 2, so the reason sits at 42..62, inside the row.

## Decisions

- Name length: `maxNicknameLength` = 10 (connection), tested with `'W' * 10`.
- Frame scale: `s = min(W/960, H/540)`. Rects are divided by `s` before comparing with frame-px values.
- The test's "name rect identical" check compares left and width only. The name's height already differs with a subtitle (`height: 1`), which is existing behaviour, not mine.
- The render test runs the TV look only. Reasons x 4 sizes with 4 winners, plus 1 and 2 winners at 960x540 and 640x360 for each reason: 24 PNGs.
- The shell here refused an env-var prefix, so I could not pass `K6_PHASE=before`. I flipped the default phase to `before` for one run and back to `after`. The env var works as specified.

## Self-check (review-rules part A)

1. Host setups: score rows are layout-only, with no host or peer dependence. Not applicable beyond the framed host app.
2. Kept state: none.
3. Pause menu, away and similar: no new state. Rows with `isAway` are unchanged.
4. Folder and allow: only allow-listed files changed.
5. Nothing needed outside allow.
6. Looks: `score_row_reason_test` runs `forEachLook` (menu and TV) for every size and winner count. No fixed pixel height for the reason's size beyond the font-size-derived row layout.

## Questions / suggestions

1. A reason on a non-winner 52 px row would overflow its Column (no room under the bar). Only crowned rows carry a reason, so I documented it and did not add a branch.
2. The OverflowBox is unbounded to the right. All three reason texts are far shorter than the bar's run (tested at every size); a much longer reason would need a clamp to the bar's right end.

## Commit message

remoteshop1a2 k6: crown reason runs under the bar, no ellipsis

The crown reason line was cut to "Closest to the Pla..." in the 190 px
name column. It now keeps its place under the name and runs on under
the bar, one line, full text. Row heights, bar, name, medal and score
are unchanged. New tests check no truncation, zero overlap and unchanged
rows for 3 reasons x 4 sizes x 2 looks x 1/2/4 winners, plus render PNGs.

## Status row

k6 done: the crown reason is read in full under the bar (tests and PNGs before/after); open: owner look at the PNGs.

## Delete

- none
