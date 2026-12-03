# c5 report: running-thumb-batch SKILL.md draft

## Summary

- Wrote `docs/briefs/m17/rec1/running-thumb-batch-SKILL-draft.md`: header (target `.claude/skills/running-thumb-batch/SKILL.md` at f0fc47ac, applied by the owner), then one block per line with `old:` (exact current line) and `new:`.
- No file under `.claude/` was changed. No Dart files changed; the check was docs-only (`tests-first: exempt docs`).
- Changes drafted: `:32`, `:50`, `:59` (add the "Never git add or git commit directly" line), M5 inserted after `:59`, `:64`, `:67`, a new Never-list bullet inserted after `:81`, `:88`, `:98`, `:100`.
- `:63` and `:66` are listed as "no change" in the draft: neither line has commit wording, so there is nothing to route through the script (see Questions).

## Checks

Grep: each `old:` text occurs in `.claude/skills/running-thumb-batch/SKILL.md` (exact line matches, line numbers as in the file):

- `:32` `   - Commit the briefs by named paths.`
- `:50` `   - Generate REPORT.md's counts and job table with ... close with `bash tools/batch-close.sh <dir> --run-check`.`
- `:59` `   - Never commit a job by hand. Park it and re-run it through the runner.`
- `:64` `   - Minor: `docs/code-health.md`.`
- `:67` `   - Append tracker rows (notes), update the STATUS.md "Resume here" line, and commit by named paths only.`
- `:81` `- Push, tag, build, merge branches, ... stubs are committed on purpose.`
- `:88` `At batch start write ... Commit it with your first commit. At the end, rewrite it to what actually landed.`
- `:98` `Full detail is in kit section 12. Write the full report to ... and commit it. ...`
- `:100` `An inline batch (no runner) still writes ... and commits in range.`

Grep: the draft has no `E:/`, no `C:/` and no `$` followed by a digit (no matches).

Dart: none. The job changed no `.dart` file.

`tools/mine.sh`: RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested.

## Decisions

- Each `new:` keeps the old line and changes only the words the brief names; the wording "Never git add or git commit directly; never chain a commit with other commands." and the M5 sentence are used as the brief gives them.
- `:64` and `:67` route their record commits through `tools/commit-record.sh <named paths>`. `:50`, `:88`, `:98` and `:100` get the same route. `:98`: the runner job commits REPORT.md.
- The new Never-list bullet names `bash tools/commit-record.sh` and an absolute path as forbidden forms; the script is called from the repo root as `tools/commit-record.sh`.

## Questions

1. `:63` (Trivial: fix by hand) and `:66` (full check.sh and agent-cost) have no commit wording. Should either get a commit-record route, or stay unchanged as drafted?
2. `:50` says "batch-close's records go through the script". I could not check what batch-close commits, so the wording follows the brief. Please confirm.
3. `:64`: I added "that record commits through `tools/commit-record.sh`" to the Minor line; the brief names the wrap change but not this wording. Please confirm.
4. The header says "at f0fc47ac"; I did not check that commit exists (no git commands run). Please confirm.
5. Commit wording follows docs/driver-kit.md section 11 as the brief says, but I did not read it (the brief says not to read c4's result); the words are the brief's, not checked against section 11.

## Suggestions

- After the owner applies the draft, run `tools/brief-check.sh` only if this doc changes; it is not needed for the SKILL change itself.

## Commit message — a draft

Draft running-thumb-batch SKILL.md change for the owner to apply (rec1 c5)

Adds the m17 rec1 c5 draft of the running-thumb-batch SKILL.md change as a plain
file in the batch folder. The owner applies it; this commit changes nothing under
.claude/.
Record commits go through tools/commit-record.sh with named paths; drivers never
git add or git commit directly and never chain a commit.
A refused record commit PARKs the batch; the owner decides a script or permission
fix, with no re-run by gates or main.
Each block gives the exact current line and its replacement.

## Status row

m17 rec1 c5: SKILL.md change drafted in the batch folder (commit-record rules, M5 PARK line); the owner applies it to .claude/ at f0fc47ac; open: `:63`/`:66` wording and the batch-close line need the owner's confirmation.

## Delete

- none
