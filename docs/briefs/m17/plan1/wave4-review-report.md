# Wave 4 review: plan1 f2 (section 2c cites C1-C9)

## Summary

Verdict: small fixes
Counts: must 1, should 2, could 0
- must: C1 cites `packages/party_host/lib/src/city/night_adapter.dart:114`, a line that does not exist (the file has 95 lines).
- should: C9 cites the wording line, not the rule that makes "same level again" show only when true.
- should: C5 puts an unsupported claim ("the banner does not cover the countdown") into a Must see cell.

## Findings

- **must** docs/test/system-test-plan.md:125 C1 cites `night_adapter.dart:114`, which is past the end of the file (95 lines); the start of the night is `cityNightFor` at `night_adapter.dart:89-93` → cite `night_adapter.dart:89-93` (`cityNightFor` calls `CityNight.start`).
- **should** docs/test/system-test-plan.md:133 C9 cites `night_captions.dart:43`, which only maps the reason to its phrase; the rule that picks `steady` is `packages/party_host/lib/src/night/night_director.dart:118-119` (steady when the tier equals last round's) → cite `night_director.dart:118-119` and keep `night_captions.dart:43` as the wording.
- **should** docs/test/system-test-plan.md:129 C5 says "the banner does not cover the countdown (no line found)" in the Must see column; no code line supports it, so it is a rule with no evidence → move it to a note outside the Must see cell, or drop it (owner's call, see Decisions).

## Decisions to confirm

- C5 "the banner does not cover the countdown" is kept as a Must see claim with "no line found". Why: the rule may be real and only undocumented in code; Claude or the owner should say whether it is a rule to test.
- C2 and C8 keep doc-comment cites (`choice_round.dart:156` in packages/connection, `score_row.dart:153`). Why: both comments state the behaviour; a reader can verify them, so this is acceptable.
- C4 and C8 both cite `night_scoreboard_widgets.dart:189`. Why: it is the one line passing the crown reason to the row; the wording is at `night_text.dart:59`. Fine, but the two rows share a cite.

## Could not check

- not read: docs/coding-guidelines.md in full (the change is docs-only; no code rule applies to the diff).
- not read: `night_final.dart:45` (the f2 report says it maps the crown step; no row in the plan cites it).
- not read: `stop_controller.dart:290` (the f2 report says it starts the hold; not cited in the plan).
- not run: `tools/mine.sh` (the f2 report says RESULT ok; I cannot run it from here, and the diff has no code).
- Systest titles for the five files named in C1-C5 were checked by grep (titles match the Automated? cells); their bodies were not read, so "the made save is not asserted" (C2) is not verified.
- Line numbers in the Findings for system-test-plan.md are computed from the diff hunk (`@@ -122,15`), not read from the file.
- docs/briefs/m17/plan1/run-findings.md: searched for f2 and C1-C9 terms; no matching entry. Not read in full.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

Review of plan1 f2: record the cite findings

Wave 4 review of f2 (section 2c cites C1-C9). Findings only, no fixes.
One cite (C1) points past the end of night_adapter.dart; C9 cites the
wording rather than the director rule; C5 has a claim with no line.
Report only; no code or plan change.

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

plan1 wave4 review of f2: done, verdict small fixes (1 must, 2 should); open: fix C1 cite, C9 cite, C5 claim.

## Delete

- none
