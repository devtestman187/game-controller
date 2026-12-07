# k6 report: driver protocol as the running-thumb-batch skill draft

tests-first: done (sync-agents-test.sh cases and fixture written before the script change; red run quoted below)

## Summary

- Tests first: added three skill cases to `tools/tests/sync-agents-test.sh` after the bad-option case, plus the fixture.
- Red run on the old script: the three new cases fail (the old script rejects `--skills-dest` with exit 2); the six old cases pass.
- `tools/sync-agents.sh`: new `--skills-src` (default `.claude/skills`) and `--skills-dest` (default: `skills` next to the agents `--dest`) options. Each `<skills-src>/<name>/` folder is copied file by file to `<skills-dest>/<name>/`, printed as `copied: skills/<name>/<file>`. `--check` prints `differs: skills/<name>/<file>` for a missing or different copy. An absent skills source is not an error. Usage text and header comment updated.
- Green run: all 9 cases PASS.
- New `running-thumb-batch-SKILL-draft.md` (121 lines): the skill draft. Steps 0 to 5, stop and report, never-list, release notes, report and hand-back, stdin rule. Points to `docs/driver-kit.md` sections 4 to 9, 12 and 14 instead of copying the kit text. No private paths, no dollar amounts, no dates, no owner names.
- `thumb-batch-draft.md` (52 lines): frontmatter keeps its fields and gains `skills: [running-thumb-batch]`. The body is now a pointer with the input line and the required sentence.
- Choices: the skill copy is a plain `cp` (no copy note, since skills are not agents). Skill files are copied top level only (not subfolders). `--skills-dest ""` falls back to the default instead of exiting 2 (see questions).
- Self-check (review-rules part A): 1 host setup: N/A, tools and docs only. 2 kept state: N/A. 3 combinations: N/A. 4 stayed in allow: yes. 5 stops: none. 6 looks: N/A, no UI.
- No Dart files changed: `dart analyze` has nothing to check. `tools/mine.sh` reported 0 files formatted, 0 analyzed, 0 tested.

## Checks run

Red run (old script, before the change), FAIL lines:

```
FAIL skills-copy-exit
FAIL skills-copy
FAIL skills-check-in-sync
tools/tests/sync-agents-test.sh: line 39: the user profile folder\AppData\Local\Temp/sync-agents-test-ffU5tr/s/running-thumb-batch/SKILL.md: No such file or directory
FAIL skills-check-differs
```

Green run (after the change, and again after the line-length fixes):

```
PASS copies-all
PASS note-and-body
PASS note-after-frontmatter
PASS check-in-sync
PASS check-differs
PASS bad-option
PASS skills-copy
PASS skills-check-in-sync
PASS skills-check-differs
```

Values computed for the expectations: `n_src` = number of `.claude/agents/thumb-*.md` files (copies-all compares it to the copy count); the skill copy is compared with `cmp` against the fixture; the edited copy adds the line `extra`, so `--check` must exit 1 and print `differs: skills/running-thumb-batch/SKILL.md`.

Other checks:
- `grep -c "skills:" docs/briefs/m17/kit1/thumb-batch-draft.md`: 1.
- Line counts: `running-thumb-batch-SKILL-draft.md` 121 (under 500); `thumb-batch-draft.md` 52.
- Private paths and dollar amounts in the skill draft (`E:/`, `C:/`, `$` + digit): no match. The first try was refused as a Bash command and was reworded as a Grep search, which returned no match.
- `tools/mine.sh`: `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested` (run twice, before and after the fixes).
- Line length: no line over 120 columns in `tools/sync-agents.sh` or `tools/tests/sync-agents-test.sh` after the fixes.

## Hand-over

Files are in place and green. The owner applies the two drafts to `.claude/agents/thumb-batch.md` and `.claude/skills/running-thumb-batch/SKILL.md` after kit1 pushes. Nothing was copied to `~/.claude`; `tools/sync-agents.sh` was not run outside its test. `docs/driver-kit.md` is untouched.

## Questions

1. `--skills-dest ""` currently falls back to the default folder. Should an empty value exit 2, as an empty `--dest` does?
2. Only top-level files of each skill folder are copied. Should skill subfolders (for example `scripts/`) be copied too? The brief does not say.
3. The owner runs the script later: with the default options it copies `.claude/skills` into `~/.claude/skills`. Is that the intended user-level location for skills?

## Suggestions

- The draft's Steps 0 to 5 are long (about 120 lines). If the owner wants it shorter, the step 3 wait rules could move wholly into kit section 5.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

```
kit1 k6: driver protocol as the running-thumb-batch skill draft

Move the batch driver protocol out of the thumb-batch agent draft into
a skill draft; the agent draft becomes a pointer with skills: set.
sync-agents.sh copies a skill folder (--skills-src, --skills-dest) and
--check reports differs: skills/<name>/<file>. Tests first: the three
skill cases failed on the old script, then passed.
```

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

kit1 k6: done, the running-thumb-batch skill draft and the sync-agents skill copy are green; open: the owner applies both drafts to .claude/ after kit1 pushes, and the three questions in k6-report.md.

## Delete

- none
