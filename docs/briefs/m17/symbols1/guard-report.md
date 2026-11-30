# symbols1 guard: report

## Summary

Read-only job: this report is the only file changed. The patch was read, not applied (the runner applies `ci-guard.patch`).

Patch summary (`ci-guard.patch`, one file: `.github/workflows/release.yml`, two hunks):

1. Adds no new steps. It only changes the `if:` of two existing steps.
2. "Upload the phone app to Google Play": adds `&& github.event_name != 'workflow_dispatch'` to the existing condition.
3. "Upload the TV app to Google Play": same added clause.
4. Existing conditions kept: `env.HAS_PLAY_ACCOUNT` (line 47, from `secrets.PLAY_SERVICE_ACCOUNT_JSON`), `vars.PLAY_TRACK_APP` / `vars.PLAY_TRACK_TV`. No new secret or var.
5. Effect: a manual `workflow_dispatch` run skips both Play uploads; tag runs are unchanged.
6. Check in the owner-approved manual run: both Play steps show as skipped; build and artifact steps run.

Decisions: summarised the patch as it is; it adds no steps, unlike the brief's wording.
Tests: none run (CI configuration, `tests-first: exempt`). Self-check: part A items 1-6 are not applicable (no app code, no UI).

Questions:
1. `tools/tests/symbols-guard-test.sh` (the job test) is missing from the worktree. Who creates it?
2. The brief says "what each added step does", but the patch adds no steps. Intended, or should the other `ci-*.patch` steps be covered here?

## Hand-over

Report written. Patch not applied. Next: owner-approved manual run to confirm the skip behaviour above.

## Commit message — a draft

Guard Play uploads off manual (workflow_dispatch) runs

Add `github.event_name != 'workflow_dispatch'` to the `if:` of the
phone and TV "Upload to Google Play" steps in release.yml, so a manual
run builds and archives symbols but does not publish to Play.
Tag-triggered releases are unchanged. No new secrets or vars are read.
Covered by the owner-approved manual run; tools/tests/symbols-guard-test.sh
is still to be added.

## Status row

symbols1 guard: patch for the Play upload guards on manual runs is written and summarised (ci-guard.patch, not applied); open: the guard test file and the owner's manual run to prove it.

## Delete

- none
