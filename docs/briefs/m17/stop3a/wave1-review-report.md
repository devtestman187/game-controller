# stop3a wave1 review: k1, pz, w2b (read-only)

## Summary

small fixes
Counts: must 0 · should 4 · could 5
- rules.dart:229: `gateTargets` (the Plaza guard for "never offered") has no caller in lib; the owner rule holds only in the pure function, not in play.
- k1-report.md:1: the k1 report has no review-rules part A self-check (A1 to A6), which guidelines §11 requires of every job.
- pz-report.md:25: pz ran raw `flutter test` twice, against the worker rule that tests run only through tools/mine.sh.

## Findings

- **should** packages/party_host/lib/src/city/rules.dart:229 `gateTargets` and `gateOffered` have no caller in lib (only tests); nothing live offers a gate, so "not offered on the Plaza" (owner, Nov 28) is untested in play and unenforced → when gate offering is wired, it must go through `gateTargets`; the pz report should say so instead of "No gate is offered there".
- **should** packages/party_host/lib/src/city/board.dart:95, packages/party_host/lib/src/city/rules.dart:231, packages/party_host/lib/src/city/city_night.dart:260 the Plaza is written three ways (`road.length - 1`, `rules.roadLength - 1` twice), with no shared name, so one drift breaks the rule silently → add one named helper in rules.dart (e.g. `plazaTileIndex(roadLength)`) and use it in all three.
- **should** docs/briefs/m17/stop3a/k1-report.md:1 the report has no part A self-check (every host setup, kept state, combinations, folder, stop, looks) and no Summary block (also logged in run-findings.md:1 and STOP.md:24) → add the six self-check lines, each with its test.
- **should** docs/briefs/m17/stop3a/pz-report.md:25-26 `flutter test test/city/city_night_test.dart` and `flutter test test/city/art/city_scene_test.dart` were run directly, not through tools/mine.sh (G9) → rerun both through tools/mine.sh; no code change.
- **should** packages/party_host/test/city/city_night_restore_test.dart:61 `restored!.board.gate` relies on a `!` that the line before (`expect(restored, isNotNull)`) does not prove in Dart → use `restored?.board.gate` (the line before already fails the test if null).
- **could** packages/party_host/test/city/stop_cards_test.dart:87 "ids are unique within the stop" checks only that a two-card list has two ids, which the literal guarantees → drop it, or keep it as a pin on the stop's card list.
- **could** packages/party_host/test/city/stop_cards_test.dart:26 "Save has the id save" asserts the constant against its own literal, with no behaviour behind it → fold the id check into the first group's Save assertion.
- **could** packages/party_host/test/city/stop_cards_test.dart:14 no case for `tilesLeft: 0`, though the w2b decision (Build disabled, maxCount 1, stop_cards.dart:39-40) is a rule that should be pinned → add one case.
- **could** packages/party_host/test/city/stop_cards_test.dart:78 the test name "for both looks of Build" uses "look" for the Build variants; review-rules A6 uses the word for menu and TV → rename to "for both Build cards".
- **could** packages/party_host/lib/src/city/stop_cards.dart:56 `StopReveal` is a second public type in the card file, with no caller in lib → move it to its own file when the reveal is wired (guidelines §3).

## Decisions to confirm

- k1: brief step 1 (b) and (d) were not added as new tests; the existing tests "a Kids night can be City Rush…" (night_setup_screen_test.dart) and "a Kids City Rush night plays with no Roadworks offer…" (night_adapter_test.dart:107) cover them. Confirm this instead of duplicates.
- k1: `useKids` now keeps `state.cityRush` (night_settings.dart:255-256). A Quick night stays Quick; this matches the owner's note.
- pz: two existing rules_test.dart expectations changed value (roadLength - 1 to roadLength - 2 at about lines 263 and 282), because the new rule excludes roadLength - 1. This is a rule change, disclosed in the report; it is not a weakened check. Confirm.
- pz: a Plaza gate in a save is dropped silently (city_night.dart:258-260), with no LogSink line (guideline §7). The report asks this too. Confirm.
- pz: the Plaza formula uses `road.length` in board.dart and `rules.roadLength` elsewhere; they match for the standard board only.
- w2b: a Build with no tile left is disabled and sent with maxCount 1 (stop_cards.dart:39-40). The brief was silent on this.
- w2b: the gated Build costs `tileCost` and is enabled at `bolts >= tileCost` (stop_cards.dart:45-51); there is no separate gate price.
- w2b: `StopReveal.builds` is 0 when saved or gated only as a doc contract (stop_cards.dart:53-55); no assert.

## Could not check

- The "tests fail on the old code" evidence (k1 reverted fix, pz "before the fix" run): the runner output is not in the repo, so I cannot confirm it from here.
- The package test counts disagree for one package: k1 `OK 186`, w2b `OK 199`, pz `OK 296` (pz-report.md:24). I cannot reconcile them from the reports.
- Whether any UI picks the Plaza tile: lib has no gate-offer caller (see first finding).
- Docs: wave1 touched no docs; I did not check docs/briefs/m17 for wording about gates on the Plaza.
- Analyzer and format were not run by me (read-only job). Line-length check (lines over 120 columns) on the changed files: none found in the changed lines.

## Commit message — a draft

stop3a wave1 review: findings for k1, pz and w2b

Review of the three wave1 jobs against their briefs and the guidelines. No code
changed; this report is the only file written.
Findings: no must; four should (gateTargets has no live caller, the Plaza rule
is written three ways, the k1 self-check is missing, pz ran raw flutter test),
and five could.
Open for Claude: verify the should findings, decide the owner-facing decisions.

## Status row

stop3a wave1 review (k1, pz, w2b): done, read-only, findings in the report. Open: Claude to verify the four should findings and the decisions to confirm.

## Delete

- none
