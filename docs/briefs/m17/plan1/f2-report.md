# f2 report: re-check of section 2c cites C1-C9

## Summary

Checked each cite in rows C1-C9 of section 2c of `docs/test/system-test-plan.md` against the code, and each systest file named in Automated? (all five exist; titles checked by grep). Changed only the cite cells; no other row, intro line or section touched.

Per row (one line each):

- C1: fixed: `night_adapter.dart:74` (decideChampions, not round 1) -> `night_adapter.dart:114` (starts the night and its first round); `night_start_screen.dart:33` (an import) -> `night_start_screen.dart:41-44` (the night starts and the round follows).
- C2: OK. `choice_round.dart:156` shows the away player's set pick is final (line 157); `stop_controller.dart:24` is `stopGrace` = 30 s.
- C3: OK. `stop_controller.dart:28` is `lockInHold` = 2 s; line 290 starts the hold.
- C4: fixed: `night_scoreboard_widgets.dart:55` (class declaration) -> `night_scoreboard_widgets.dart:189` (the crown reason as the row subtitle). `night_text.dart:59` (`crownPlaza`) kept; `night_final.dart:45` maps the step to it.
- C5: fixed: `city_stop_panel.dart:109` (`nameOf` line) -> `city_stop_panel.dart:128` (gate lines to the seat list) and `:132` (doc of the gate lines); `stop_seat_column.dart:47` (constructor) removed; banner at `:192-200`. The countdown rule: no line found, said so in the row.
- C6: fixed: `night_start_screen.dart:72` (a field) -> `night_start_screen.dart:176` (the no-seat comment: buttons wait until the first player joins).
- C7: fixed: `lobby_music.dart:10` (a `part` line) -> `city_stop_panel.dart:71` (calls `holdSilent`) and `lobby_music.dart:135` (`holdSilent`).
- C8: fixed: `score_row.dart:152` (doc line) -> `night_scoreboard_widgets.dart:189` (passes the crown reason as the subtitle); `score_row.dart:153` (the `subtitle` field) kept in the same cell.
- C9: fixed: `night_text.dart:26` (blank line) -> `night_captions.dart:43` (the phrase "the same level again" for `DirectorReason.steady`, the only case that shows it).

Systest check (file exists; title read by grep):
- C1 `phone_host_night_test.dart:63`: "a phone host plays a whole City Rush night with two remote phones by wire" - matches.
- C2 `stop_drop_rejoin_test.dart:117, :148`: away inside the stop gets Save at the close; away past 30 s misses the stop, Save by default - matches "partly".
- C3 `stop_lock_hold_wire_test.dart:33`: closes by itself after the hold, not at 30 s - matches "partly".
- C4 `night_end_restart_test.dart:49`: crown on the City Rush champions - matches "crown, not the wording".
- C5 `gate_test.dart:95, :102`: banner, gate and open-the-gate card - matches "partly".

Check: `tools/mine.sh` after the edits: RESULT ok (0 files formatted, 0 packages analyzed or tested; docs only).

## Decisions

- Kept a cite that is a doc comment when the comment states the behavior (C2 `choice_round.dart:156`, C8 `score_row.dart:153`).
- Cited the caller of `holdSilent` (C7) because the lobby_music line only declares it.

## Questions

1. C5 says "the banner does not cover the countdown". No line in the gate banner code shows that; the row now says "no line found". Is it a rule to test or a note to drop?
2. C2 "the made save is not asserted": the test at `stop_drop_rejoin_test.dart:117` is titled for a save at the close, so the Automated? cell may be too weak or too strong; not changed.

## Suggestions

- The rows C6-C9 have no systest; the cites now point at the behavior lines, which a test can use as the assertion target.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

plan1 f2: re-check section 2c cites C1-C9

Replace the cites in rows C1-C9 of the system test plan that were a
declaration, an import, a blank line, a constructor or a field, with the
line that shows the behavior in the Must see column. C5 notes that no line
shows the countdown rule. Docs only; no code or test change.

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

plan1 f2: section 2c cites C1-C9 re-checked; C1, C4-C9 fixed, C2-C3 kept; open: the C5 countdown rule has no line, a question for the owner.

## Delete

- none
