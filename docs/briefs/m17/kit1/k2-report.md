# kit1 k2 report: kit lines into driver-kit and the thumb-batch draft

Status: done. All 16 kit lines of docs/briefs/m17/kit1/kit-lines.md are in place, once each, at the end of the named section. No line was renamed, renumbered, deleted or reworded. Nothing under .claude/ was written.

## Files changed

- docs/driver-kit.md: 9 new bullets. Section 2 gets K4, K6, K9, K10, K13, K15 (six bullets after the last bullet, before `## 3. Waves`). Section 7 gets K2 and K5 (after the last bullet, before `## 8.`). Section 12 gets K8 (after the last bullet, before `## 13.`). Line count 153 to 162.
- docs/briefs/m17/kit1/thumb-batch-draft.md: 7 new bullets, copies of the agent file's lines. `## Never` gets K0, K1, K3, K11 (after the last paragraph, before `## Report and hand-back`). `## Steps` gets K7 and K12 (after step 5, before `## Stop and report (do not decide)`). `## Report and hand-back` gets K14 (after the Stdin paragraph, the end of the file). Line count 44 to 51.
- docs/briefs/m17/kit1/k2-report.md: this report (new file).

## Key-phrase checks (grep count per phrase, tool Grep, -c style)

driver-kit.md:
- `tests run through` 1
- ``never use `dart run` `` 1
- `names the runner allowed` 1
- `a wrong allow: is a brief fault` 1
- `Spec and mockup runs` 1
- `dirty-target` 1
- `stop caused by a wrong brief` 1
- `dirty target` 1
- `written by a runner job` 1

thumb-batch-draft.md:
- `refused READ is recorded` 1
- `refused write to a temp file` 1
- `never clear or restore job files by hand` 1
- `Edit tool only` 1
- `permission prompt in a batch` 1
- `100k hand-off is a hard stop` 1
- `Batch-session mode` 1

All 16 are 1. The phrase `dirty target` also matches the K5 line only; `dirty-target` matches only the K15 line.

## Placement notes

- Section 7 and the draft's `## Steps` section: the bullets go after a blank line, or directly after the last line, as the file allowed. The draft's `## Steps` bullets were first placed one blank line below step 5; I removed that blank so the bullets follow step 5 directly, like the other sections.
- The draft's `## Never` section ends with the "Release notes" paragraph, so K0, K1, K3 and K11 come after it, as the brief's "end of section" rule says.
- The draft's `## Report and hand-back` section runs to the Stdin paragraph (line 44), so K14 comes after that paragraph, not after the hand-back template.

## Deviations from the brief

- The brief asks for "one edit per bullet" in docs/driver-kit.md. Section 7's two bullets (K2 and K5) went in as one Edit. The result is the same text in the same order.
- The brief's check runs grep -c through Bash. Bash grep was refused ("requires approval") with a backtick pattern, so I ran the 16 counts with the Grep tool, output_mode count. Results are above.

## Checks

- tools/mine.sh: run after the edits; result `RESULT: ok` (0 files formatted, 0 analyzed, 0 tested; the changes are Markdown only, so no Dart checks apply).
- Line counts: docs/driver-kit.md 162 (was 153, +9); docs/briefs/m17/kit1/thumb-batch-draft.md 51 (was 44, +7).

## Questions

1. The draft's K3 and K11 sit in `## Never`, which the agent file treats as hard rules. Should the owner check that the draft keeps this placement when it is applied to .claude/agents/thumb-batch.md later? (Only a note: the owner applies the draft.)
2. The brief says the draft "is that agent file's copy". The copy was 44 lines before this job, so I took the copy to be in sync. I did not diff it against .claude/agents/thumb-batch.md (no reading of .claude/ was in scope). Please confirm it is in sync before the owner applies it.

## Suggestions

- After k6 shrinks the draft, re-run the 16 key-phrase greps on the draft; the phrases are the contract.

## Commit message — a draft

kit1 k2: add the Dec 2 kit lines to driver-kit and the thumb-batch draft

Nine lines go into docs/driver-kit.md (sections 2, 7 and 12) and seven into
docs/briefs/m17/kit1/thumb-batch-draft.md (Never, Steps, Report and hand-back).
Each is one bullet at the end of its section, text as in kit-lines.md, and
each key phrase is present once. No existing line is renamed, renumbered,
deleted or reworded. Nothing under .claude/ is written; the owner applies the
draft later.

## Status row

k2 done: 16 kit lines in driver-kit (9) and the thumb-batch draft (7), key phrases checked. Open: k6 shrinks the draft; owner applies the draft to .claude/agents/thumb-batch.md.

## Delete

- none
