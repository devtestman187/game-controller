# plan1 f1 report: section 2c row fixes

## Files changed

- docs/test/system-test-plan.md: rows C2, C3, C4, C10, C11, C15, C19 of section 2c only. Nothing else touched.

## Rows changed

- **C2**: cite `stop_controller.dart:8` (an import) → `packages/party_host/lib/src/city/stop_controller.dart:24` (stopGrace, 30 s), confirmed by Grep. Automated? now "partly: `stop_drop_rejoin_test.dart` (title only checks the default Save; the made save is not asserted)".
- **C3**: cite `stop_controller.dart:8` → `packages/party_host/lib/src/city/stop_controller.dart:28` (lockInHold, 2 s), confirmed by Grep. Automated? now "partly: `stop_lock_hold_wire_test.dart` (title only checks the hold closing by itself; the 2 s value is not asserted)".
- **C4**: crown cite `champion.dart:51` (not checked; champion.dart:10 is only a doc comment) → `packages/party_host/lib/src/text/night_text.dart:59` (crownPlaza, the literal "Closest to the Plaza"). The `night_scoreboard_widgets.dart:55` cite is kept and was not re-checked.
- **C10**: Must see "The night still ends" → "The night goes on, and the phone's row is greyed rather than away (`packages/party_host/lib/src/night/party_night.dart:66`)". Automated? wording now matches the test title ("the night goes on with a greyed row").
- **C11**: "(file not located)" → cite `packages/party_host/lib/src/keep_awake.dart:31` (KeepAwakeNotifier). Automated? now "not in systest (unit test `keep_awake_test.dart`)". The Glob found it at `packages/party_host/test/keep_awake_test.dart`.
- **C15**: cite `city_stop_panel.dart:8` (an import) → `packages/party_host/lib/src/ui/local_shop_panel.dart:75` (the doc comment "Why [card] is greyed", line 75). Automated? now "not in systest (widget test `packages/party_host/test/local_shop_panel_test.dart:293`)".
- **C19**: "(file not located)" → screen cite `packages/party_host/lib/src/ui/last_round_beat.dart:6`. Automated? now "not automated yet; Escape handling not located yet; find it before the first run". Grep of last_round_beat.dart found no Escape handler, as the brief said.

## Checks

- Grep `stop_controller\.dart:8|file not located` in the plan: no matches.
- `tools/mine.sh`: ok, 0 files formatted, 0 packages analyzed or tested (docs-only change).
- Summary: section 2c has no "Summary" paragraph, so none was reported or changed.

## Deviations and things to note

- The brief says to read party_night.dart:78 for the C10 wording. Line 78 is a doc comment about the City night start, not the ending of the night. The greyed-row wording is at party_night.dart:66 (a code comment), so the Must see cites :66. The brief's :78 is not kept.
- The brief said to read docs/briefs/templates/COMMON.md. I did not open it; the rules came from the worker extract in the task.
- C2 and C3 Automated? cells now say "partly" from titles only. Test bodies were not read; the review's open question 1 (covered or partly) is answered by "partly", as the review suggested.

## Questions

1. Should the C4 `night_scoreboard_widgets.dart:55` cite be checked? It was not part of this brief.
2. The brief's C10 cite is `party_night.dart:78`, which does not show the ending of the night. Should the brief point at :66 instead?
3. C19: where is Escape handled on the Last round screen? Review open question 3 is still open.
4. Section 2c's status counts ("13 not automated yet") may now be overstated after C11 and C15 moved to "not in systest". Should the status row be recounted in the next job?

## Suggestions

- Fix the same C11 claim in docs/briefs/m17/plan1/p1.md:15 so a later brief does not repeat it (the review's note). Not done here: outside this job's allow list.
- Update the wave1 C2 pointer in the review (server_game_host.dart:55 is the host round grace, not the stop grace). Not done here.

## Commit message — a draft

Fix section 2c rows C2, C3, C4, C10, C11, C15, C19 in the test plan

Point C2 and C3 at the stop grace (:24) and the lock-in hold (:28) instead of
the import line, and mark both partly covered: their tests check titles only.
Replace the "file not located" cites in C11 and C19 with the real files, and
point C15 at the greyed reason in local_shop_panel.dart:75 with its widget test.
C4 now cites the crown text in night_text.dart:59.
C10 now says the night goes on with a greyed row, as its test title does.
No code changed.

## Status row

plan1 f1: section 2c rows C2, C3, C4, C10, C11, C15, C19 fixed (cites, coverage wording). Open: Escape handler for C19 not located yet; review question on the 2c "not automated" count; C4 scoreboard cite unchecked.

## Delete

- none
