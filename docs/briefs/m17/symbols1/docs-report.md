# symbols1 docs: report

## Summary
- Changed `docs/release.md`: added `### 9. Debug symbols (sentry-cli)` (lines 93-118) after step 8 and before `## Each release`. Section is 25 lines (limit 35).
- Table of the four uploads, with the Sentry project and step name, checked against `.github/workflows/release.yml` and `codemagic.yaml`.
- Secrets, the log lines (`upload ok` / `upload FAILED`, `: no token`, `: 0 files`), the Google Play guard, the manual-run behaviour, how to check a real release, no `--obfuscate`, and the pinned sentry-cli 2.46.0.
- Open items from SPEC, stated as open: iOS upload UNPROVEN (`ignore_failure: true`), Windows PDB presence, Flutter engine symbols.
- Checks: `tools/mine.sh` (see the run result below). No code touched; tests-first exempt (documentation).

## Decisions
- The test-event step is not in `release.yml` yet (the `ci-testevent.patch` has not landed), so the doc says "when it is in release.yml" instead of stating it as present.
- Named the iOS step as "Upload debug symbols to Sentry (UNPROVEN)" because that is the step name in `codemagic.yaml`.

## Review-rules part A self-check
1. Host setups: docs only, no code path. Covered by the table (phone, TV Android, TV Windows, iPhone).
2. Kept state: not applicable (docs).
3. Combinations: not applicable (docs).
4. Files: only `docs/release.md` and this report changed.
5. Stop: none needed.
6. Looks: not applicable (docs).

## Files changed
- `docs/release.md`: new section 9, Debug symbols.
- `docs/briefs/m17/symbols1/docs-report.md`: this report.

## Questions
1. The brief asks for the iOS upload to be described as UNPROVEN, and the doc does. Should the doc name the Codemagic step `Upload debug symbols to Sentry (UNPROVEN)` or the plain name, once the step is renamed?
2. The Windows PDB question: the doc says "unproven whether they are present". Does the owner want the Windows job log to be checked for `.pdb` files on the first tag?
3. `release.yml` pins sentry-cli 2.46.0 and `codemagic.yaml` hard-codes the same URL. Should the two be kept in sync by a check? (Not done here.)
4. The symbol uploads are not guarded against `workflow_dispatch` (see `android-report.md`, Q2). The doc says a manual run "skips both Google Play uploads" and says nothing about the symbol uploads. Is that intended?

## Suggestions
- Once `ci-testevent.patch` lands, remove "when it is in release.yml" from the manual-run paragraph.
- After the first real iOS build, flip `ignore_failure` and update the open item.

## Commit message — a draft
docs(release): describe the Sentry debug symbols setup

Adds section 9 to docs/release.md: which build uploads which symbols
folder to which Sentry project, the secrets used, the upload log lines,
the Google Play ordering, a manual test run, how to check a real release,
and the pinned sentry-cli version. Lists the open items as open: the iOS
upload (ignore_failure), Windows PDB presence and Flutter engine symbols.
No workflow or script changed.

## Status row
Symbols docs: release.md section 9 (debug symbols) written; open: iOS upload unproven (ignore_failure), Windows PDBs unproven, Flutter engine symbols to confirm in Sentry, test-event step not yet in release.yml.

## Delete
- none
