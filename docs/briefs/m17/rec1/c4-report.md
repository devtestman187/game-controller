# rec1 c4 report: docs/driver-kit.md no-hand-commit rules, record commits, runner push default

tests-first: exempt docs (no code; the grep list is the check). No Dart files changed.

## Files changed
- docs/driver-kit.md: section 3 (line 53) brief commit now goes through `tools/commit-record.sh <named paths>` from the batch after rec1; section 4 (lines 57-59) start line drops `NO_PUSH=1`, adds the `RUN_PUSH=1` / `NO_PUSH=1` line and the rec1 (Dec 3) history line; section 6b step 2 (line 95), section 9 step 6 (line 128), section 12 (the REPORT/commit bullet, the batch-close line and the inline-batch line, lines 146, 152, 153) route record commits through the script; section 11 (lines 138-140) gets the three new standing-rule bullets. `tools/commit-job.sh` lines, the section 7 line and the section 9 step 2 line were left as they were.
- docs/briefs/m17/rec1/c4-report.md: this report (new).

Decisions:
- Section 4 start line keeps `WORKER=claude nohup ...` and drops only `NO_PUSH=1 `.
- Section 11 first bullet worded "Driver and main's helpers: never git add/commit directly; never chain a commit with other commands." so the required phrases appear verbatim.
- The dropped.txt line (section 4, line 65) also routes through the script, as the job said "every record commit goes to the script wherever the kit says commit them".

## Checks
Grep on docs/driver-kit.md (run in this job):
- `never git add/commit directly`: line 138 found.
- `never chain a commit with other commands`: line 138 found.
- `tools/commit-record.sh <named paths>`: found at lines 53, 65, 95, 128, 152, 153.
- `PARKs the batch`: line 140 found ("A refused record commit PARKs the batch; ...").
- `RUN_PUSH=1`: line 58 found.
- `docs/briefs/m17/STATUS.md, docs/flash-lessons.md and docs/code-health.md`: line 139 found.
- `rec1 (Dec 3)`: line 59 found.
- `NO_PUSH=1 nohup`: not found (no match).
- Grep for `The runner job that writes it commits it` (the "Commit it." replacement in section 12): found in docs/driver-kit.md.

tools/mine.sh: `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested` (PASS; markdown only, so no Dart checks ran). Run once after the last edit; no fix needed.

Self-check (review-rules part A): no host setup, state or UI change in a doc-only job; items 1-3 and 6 not applicable; item 4 stayed in allow:; item 5 no overstep.

## Questions
1. Section 11, bullet 2: the brief says "with no spaces or chains", but `tools/commit-record.sh <named paths>` takes arguments. I wrote "no chain with other commands" and did not ban spaces. Confirm that reading, or give the exact wording.
2. Section 11 bullet 2 repeats the brief's wording about `bash tools/commit-record.sh` being indistinguishable from the plain call, so the allow rule's prefix guard is needed. This is the brief's text; the script's guard itself is not checked here.

## Suggestions
- Section 12 "The runner job that writes it commits it" depends on the runner actually committing the full report; check that batch-report.sh and the runner do this before relying on it.

## Commit message — a draft
docs: driver kit no-hand-commit rules and record commits via commit-record.sh

Section 11 adds the no-hand-commit and commit-record.sh rules, with the PARK rule for refused record commits.
Record commits in sections 3, 4, 6b, 9 and 12 go through tools/commit-record.sh <named paths>.
Section 4 drops NO_PUSH=1 from the start line: the runner no longer pushes by default; RUN_PUSH=1 opts in.
Logs rec1 (Dec 3) as run under the old runner with uncommitted records and a hand-back list.
Doc-only change; no code or tests touched.

## Status row
c4 (driver-kit.md): no-hand-commit rules, record commits through tools/commit-record.sh, and the runner's RUN_PUSH default are documented; open: the script's refusal behaviour is not checked here and questions 1-2 await the owner's wording.

## Delete
- none
