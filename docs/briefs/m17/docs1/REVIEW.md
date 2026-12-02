# Run review: docs1 (base a1ea9d4a, commits 8aa82a20, 712e165d, 5bae3b88)

## Summary
Verdict: one fix batch.
Counts: must 0, should 3, could 4.
The run is three docs-only jobs (d1 test plan status, d2 device rows D12-D32, d3 STATUS pre-release list); no code changed (git diff --stat: 244 insertions, 5 deletions, 9 files).
Carry-over: no `*-review-report.md`, run-findings.md, REVIEW-VERDICTS.md or docs1/STATUS.md exists, so nothing carried over. Hand-fixes: none in run.log.
Top findings:
1. docs/test/device-checklist.md:33-53: D12-D32 have no real steps or pass lines (quoted status phrases, "not specified").
2. docs/test/system-test-plan.md:181: roadmap 3b ticked [x] while its release.yml step and the Dec 20 item stay open elsewhere in the file.
3. docs/briefs/m17/STATUS.md:170: first bullet starts with an unexplained "z9c:" label.
4. docs/briefs/m17/STATUS.md:169: the new pre-release list repeats three other pre-release lists.
5. docs/test/device-checklist.md:38: D17 adds "Roadworks card" that STATUS.md:166 does not say.
Fix sizing: every file is Markdown; no controller_app (phone) test pins any of them, so no `phone` check. Findings 1-3 fit one job (3 files, no shared file).
Only the owner can answer: whether the Dec 20 old-build APK rebuild is done (Q1), the young-player playtest result (Q7), and whether the outside scoping quotes stay (Q8).

## Findings
- **should** docs/test/device-checklist.md:33-53 D12-D32 Steps and Pass cells hold the STATUS phrase (D12-D18, D20, D24 identical in both) or "not specified", so rows give no steps or pass criterion → write steps and a pass line from the source, or mark each row "needs owner detail" (from: d2)
- **should** docs/test/system-test-plan.md:181 roadmap 3b ticked [x] although its release.yml APK step is unverified and section 0, 2, 7 and 8 still call the Dec 20 APK rebuild open; line 10 "the Dec 20 action is cleared" repeats the claim → set 3b back to [ ] and line 10 to match until the owner settles it (from: d1)
- **should** docs/briefs/m17/STATUS.md:170 the first "Before first public release" bullet starts "z9c:", an internal label with no meaning to the owner → delete the "z9c: " prefix (from: d3)
- **could** docs/briefs/m17/STATUS.md:169 the new pre-release list duplicates docs/test/system-test-plan.md rows 10-11 ("before first public release") and docs/test/device-checklist.md:14 ("Before each public release") → keep one list and link the others to it (from: across jobs)
- **could** docs/test/device-checklist.md:38 D17 Check says "and the Roadworks card on a landscape phone"; STATUS.md:166 says only "landscape cards" → drop "the Roadworks card" or cite where it comes from (from: d2)
- **could** docs/test/system-test-plan.md:11 "Built since Nov 27" omits the tools6 Resume line (docs/briefs/m17/STATUS.md:1, Dec 2) → add it, or say why it is left out (from: d1)
- **could** docs/briefs/m17/STATUS.md:170-174 bullets (a), (d) and (e) cite files outside the repo (scoping decisions-log, RESUME.md) that no job read; the quotes are unchecked → re-check them there, or mark each "unchecked" in the line (from: d3)

## Open questions
1. Is the Dec 20 rebuild of the m16.3 and m16.6 APKs done? The state table says done Nov 27; sections 0, 2, 7 and 8 say open → treat as open; keep roadmap 3b [ ] until the owner confirms. (d1 Q1)
2. Does release.yml attach APKs on tags yet? → no until a tag run shows the step. (d1 Q2)
3. Should "Built since Nov 27" stay a table row? → yes; it is a one-line row. (d1 Q4)
4. D25-D32 cite "gap-audit section C"; should they cite item numbers? → use item numbers only if the gap-audit file gives them. (d2 Q1)
5. Runs column empty for D12-D32? → yes, as the brief says. (d2 Q2)
6. D19 and D21-D23 cite gap-audit items 10 and 15, which no job read; that file is not in the repo → read it in the fix job, or keep "not specified". (d2 Q3)
7. The young-player playtest (planned Nov 28 2026) has no recorded result → owner supplies it; keep "result not recorded" until then. (d3 Q1)
8. Re-check the scoping quotes before the pre-release list is used → yes, before the public release. (d3 Q2)
9. What does "z9c" refer to? No job says → delete the label (finding 3). (not asked; from my read)

## Numbers against targets
- No measurement is new in this run (docs only). No target is stated in the reviewed docs or in docs/briefs/m17/STATUS.md for the figures they quote (811 s uncached check, 971 s serial pass, 902 s and 875 s runs, 93.4% coverage), so none is marked as missing a target.
- The 40 ms per-socket settle and 10 s systest suite (system-test-plan.md, section 0 open gaps) are unmeasured, as the text says; no target is given.
- Fuse values in STATUS.md before-release bullet (d) match packages/puzzle_game/lib/src/settings.dart:168-178: startDelayS 20.0 s, startFuseMs 12000 ms, snapCutMs 1500 ms, minFuseMs 4000 ms.

## Could not check
- not read: the gap-audit file cited by docs/test/device-checklist.md:40-53; no file with that name exists in the working folder (Glob `**/*gap-audit*`).
- not read: E:/AI/m17-scoping decisions-log and RESUME.md cited by docs/briefs/m17/STATUS.md:170-174 (outside the working folder).
- Old-build APKs on the GitHub releases (the state-table claim behind finding 2): not checked; no network use.
- docs/briefs/m17/docs1/REFUSALS.md preflight row reads UNKNOWN (no worker log line): run tooling, not judged.
- Tests-first proofs: none exist and none are needed; d1 to d3 are docs-only and say so.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

docs(m17): run review of docs1 (findings only, no code)

Read the three docs1 commits as one change against the review rules.
Writes docs/briefs/m17/docs1/REVIEW.md: 0 must, 3 should, 4 could.
Nothing changed but the report; no per-job review or verdict file existed.
Co-Authored-By: Claude Haiku 5.5 <noreply@anthropic.com>

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

docs1 run review (Dec 2): done, REVIEW.md written (one fix batch: 3 should, 4 could); open: device rows D12-D32 need steps, 3b tick and the Dec 20 item, the "z9c" label, and the owner's answers (Dec 20 APK, playtest result).

## Delete

- none
