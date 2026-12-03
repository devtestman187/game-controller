# kit1 f2 report: thumb-batch draft becomes a pointer to the skill

## Summary

- Changed `docs/briefs/m17/kit1/thumb-batch-draft.md`: body from `## Steps` to end of file removed (draft lines 15-52, 38 lines). Kept: frontmatter with `skills: [running-thumb-batch]`, the opening sentence, the Input line, and the sentence `If the running-thumb-batch skill is not loaded, stop and report; do not drive from memory.` One Edit call.
- Read `running-thumb-batch-SKILL-draft.md` (121 lines) in full before editing. It has a section for each of: Steps (0-5), Stop and report, Never, Release notes, Report and hand-back, Stdin. No file was edited other than the draft and this report.

## Checks (item 2)

- Line count of `thumb-batch-draft.md`: 14 (limit 15). Lines: 1-7 frontmatter, 8 blank, 9 opening sentence, 10 blank, 11 Input line, 12 blank, 13 skill-not-loaded sentence, 14 blank line left by the cut.
- Grep `skills:`: 1 occurrence (line 6).
- Grep `## Steps`: 0 occurrences.

## Draft items the skill lacks (not added, per the brief)

The skill covers every operational step and rule. What it drops from the draft is rationale and a few details:

1. Owner-cost and incident rationale: "owner, Nov 22" on the waiter rule, the `process3: 211 calls at ~200k context, about 9% of the owner's weekly limit` figure, and `identity1 wave 1 stopped twice on this, Nov 21-22` (step 1). Also `that stale return cost a Nov 25 restart` (step 2).
2. Kit tags: `tune4 T1` (step 2), `tune4 K5` (proc-sweep step), `tune4 K1` (Stdin), `owner rule Nov 25` (release notes), `owner Dec 1` (read policy). The skill states the rules without the tags.
3. Allowance for short inline reads: "Short inline reads (20-line sed, script of 30 lines or fewer) are fine". The skill only says "Batch shell steps; aim for 60 calls or fewer" and, in Before you start, "Run scripts whose output is 30 lines or less yourself". The 20-line sed example is not there.
4. brief-check wording: the draft says Haiku "runs them and returns the flagged files"; the skill says "Haiku may run them" and drops the "returns the flagged files" part.
5. The explicit "fix every FAIL by widening allow:, moving a file to another job, or ordering the contract first" is in the skill, but the example text "(the type in an earlier wave, its users later)" is kept in the skill too; no gap there. Listed only for completeness.

None of these changes what a driver does. Items 1-2 are rationale; item 3 is a small permission; item 4 is a wording difference. Restoring any of them would be a separate skill edit (not in this job's allow list).

## Tests

No tests apply (a document); `tests-first: none`. No Dart changes.

## Checks run

- `tools/mine.sh`: `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested` (docs only; nothing to format, analyze or test).

## Questions

- Whether items 1-4 above should go into the skill (a separate job, since the skill is not in this job's allow list).

## Commit message — a draft

Point thumb-batch draft at running-thumb-batch skill

Replace the protocol body of the thumb-batch draft (Steps, Stop and report,
Never, Release notes, Report and hand-back) with a pointer. The skill
running-thumb-batch already holds these sections. Keep frontmatter with
skills: [running-thumb-batch], the opening sentence, the Input line and the
not-loaded stop. Owner-cost rationale and kit tags are not in the skill yet
and are listed in the report for a later skill edit.

## Status row

kit1 f2 done: thumb-batch draft is now a 14-line pointer to running-thumb-batch (protocol kept once in the skill). Open: rationale and kit tags (Nov 22/25, tune4) and the short-inline-read allowance are not in the skill; a skill edit would be a separate job.

## Delete

- none
