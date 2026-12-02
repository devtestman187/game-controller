# tune5 t4 — fix the stale saveBonus comment

## Summary

- Changed the doc comment on `CityRules.saveBonus` in `packages/party_host/lib/src/city/rules.dart` (was lines 102-103, now 102-103 across two lines).
- The old comment said only a last-place player with Save gets the bonus. `city_night.dart` `saveBolts` adds `saveBonus` to any player who saves or is auto-saved, so the comment was wrong.
- No code, value, or other line changed. `git diff` on rules.dart: 2 insertions, 1 deletion (the comment only).
- Comment-only change: tests-first exempt.
- Checks: `tools/fmt.sh` on rules.dart: 0 changed. `tools/mine.sh`: format ok, analyze ok, 465 tests in packages/party_host pass.

## Decisions

- The brief's owner line says "only with the study's batch". I read this as a note for the batch runner, and the job's `do:` section is explicit, so I made the edit.
- Wording follows the brief: "any player", "when they save at a stop", "or are saved automatically (absent seat, or no choice when the 30 s ends)". I kept it to two lines.

## Self-check (review-rules part A)

1. Host setups: comment-only, no runtime path changed; covered by the existing 465 tests passing.
2. Kept state: none touched.
3. Pause menu, host away, player away, Get ready, dropped link, results, leaving: no behaviour change.
4. Stayed inside `allow:` (rules.dart and this report).
5. No stop needed.
6. Looks: no UI change.

## Questions

1. The owner line ("only with the study's batch") may mean this should wait for the batch runner. Tell me if this job should be held instead.

## Suggestions

- None.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

```
tune5: correct the saveBonus doc comment

The comment said only a last-place player with Save gets the
save bonus. saveBolts adds it to any player who saves at a stop
or is saved automatically, so the doc now says that. Comment only.
```

## Status row

tune5 t4: saveBonus doc comment corrected to match saveBolts (done); the owner's "with the study's batch" timing is open.

## Delete

- none

## Hand-over

- Files changed: `packages/party_host/lib/src/city/rules.dart` (comment only), `docs/briefs/m17/tune5/t4-report.md` (this report).
