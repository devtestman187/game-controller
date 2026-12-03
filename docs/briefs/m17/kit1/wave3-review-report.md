# Wave 3 review (kit1 ka, k6, ke)

## Summary

Verdict: needs Claude (the play-test count is wrong by its own definition; the thumb-batch draft was not shrunk).
Counts: must 2, should 4, could 4.
1. tools/check.sh:104 prints `Play tests ...: 2`; the systest folder has 30 play-test calls, because the helpers `systestWidgets(` (a wrapper of testWidgets, systest_support.dart:296-297) are not matched. check-summary-test.sh:98 uses the same pattern, so it passes on the wrong number.
2. docs/briefs/m17/kit1/thumb-batch-draft.md:15-52 still holds the whole protocol; the k6 brief asks for a short pointer, and k6-report.md:12 says it is one.
3. tools/sync-agents.sh:64 drops a failed skill copy without a message and the script still exits 0.

## Findings

- **must** tools/check.sh:104 The count pattern `^[[:space:]]*(test|testWidgets)\(` misses the project's `systestWidgets(` calls, so the summary shows 2 where the folder has 30 (28 `systestWidgets(` lines plus 2 `testWidgets(` lines, counted over `*_test.dart`) → count `systestWidgets(` too (anchored pattern `^[[:space:]]*(systestWidgets|testWidgets|test)\(`), and make the summary, driver-kit.md:62 and the test say 30.
- **must** docs/briefs/m17/kit1/thumb-batch-draft.md:15 The body keeps Steps 0-5, Stop and report, Never, Release notes and Report and hand-back (lines 15-52), so the protocol is held twice and the two copies will drift; k6-report.md:12 says "the body is now a pointer", which is false → delete lines 15-52, keep the input line (line 11) and the required sentence (line 13).
- **should** tools/sync-agents.sh:64 `cp ... && echo` prints nothing when the copy fails, and `stale` stays 0, so the script exits 0 with the skill not copied → `cp ... || { echo "failed: skills/$skill/$file" >&2; exit 2; }`, as `mkdir` does at :63.
- **should** tools/tests/check-summary-test.sh:98 Case (a) builds its expected count with the same grep as check.sh (:104), so the test cannot tell a wrong pattern from a right one → expect the literal count of the folder (30 after the fix above) and add a fixture line `systestWidgets(` to case (b).
- **should** docs/driver-kit.md:62 says plan1's 3-versus-30 mismatch "differed because they counted differently", which is stated as fact; ka-report.md:35 says those numbers were not checked → remove the clause, or say what the 30 counts (the `systestWidgets(` helper, per the first finding).
- **should** docs/briefs/m17/kit1/ke-report.md:1 The report has no review-rules part A self-check (six one-line answers); k6-report.md and ka-report.md have one → add the six lines, with the test that shows each.
- **could** tools/check.sh:276 The summary still names `packages/party_host/test/systest` when CHECK_SYSTEST_DIR points elsewhere, and the "Logs: newest thumbparty-check-* folder under the system temp dir" text is repeated at :121, :278 and :281 → take the path from the same variable and keep the Logs text in one variable.
- **could** tools/tests/sync-agents-test.sh:35 No case covers an absent skills source (brief item 4: "no error") or the default `--skills-dest`; the header at lines 2-4 does not mention skills → add one case for each and a header line.
- **could** docs/briefs/m17/kit1/ka-report.md:34 The refusal sentence is at docs/driver-kit.md:68, not :67 as the report says → correct the line number.
- **could** tools/proc-mask.sh:8 A backslash path with no drive letter (`\Users\[masked]`) passes unmasked, while the brief's test (b) forbids backslashes → add `\\` to the path rule, with a case.

## Decisions to confirm

- The count pattern: ka followed the brief's anchored regex, which gives 2; the owner should say whether a `systestWidgets(` call is a play test (it is in the code: systest_support.dart:296-297) before the count is fixed.
- ka added case (e) (check-summary-test.sh:141-147) beyond the four cases the brief names; it is a useful test, but it is outside the list.
- ke's case (b) exempts only the literal `flutter_tester/dart` before the slash check (proc-mask-test.sh:23-24); listed in ke-report.md:44, correct if the owner accepts it.
- k6: `--skills-dest ""` falls back to the default, while `--dest ""` exits 2 (sync-agents.sh:32-33); pick one rule.
- k6: only top-level files of a skill folder are copied; a `scripts/` subfolder is skipped without a message (sync-agents.sh:57-58).
- k6: skill copies carry no copy note, and the default target is `~/.claude/skills` (sync-agents.sh:33; k6-report.md:13 and :60).

## Could not check

- Nothing was run: this is a read-only review. The red and green lines in the three reports are taken from the reports; run.log has no test output.
- run.log:134-135 "checks failed twice on the combined tree after k6 ka ke": the cause is not in run.log, and the check log folder is not in the worktree (Glob of `.dart_tool/run-jobs/docs_briefs_m17_kit1/*` found nothing). The second combined check passed (run.log:159-162).
- run.log:155-157 "resume ka/k6/ke (applied by hand, not committed yet)": which edits were made by hand is not recorded, so the "never by hand" rule cannot be checked.
- The `skills:` key in thumb-batch-draft.md:6 was not checked against the agent file format.
- Masking in a live run: the last sweep before the commit listed 0 processes (run.log:141), so no ORPHAN or OLD line after a5b7e953 shows the masked format.
- docs/coding-guidelines.md was not opened in full; the guideline checks used the rules in the worker extract.
- tools/tests/check-failfast-test.sh and tools/tests/process3-fix1-test.sh were not opened; ka's pass claim for them is not checked.
- run.log:33 and :35 hold `E:\` and `flash-*` paths from refusal notes; they are outside the ke job (proc-sweep only).

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

```
kit1: review of the wave 3 jobs (ka, k6, ke)

The review of ka, k6 and ke against their briefs, the coding
guidelines and the review rules. Findings only; no code or
document was changed. Two must findings: the play-test count
misses the systestWidgets helper (2 printed, 30 in the folder),
and the thumb-batch draft still holds the protocol its brief
asked to be a pointer. Four should findings and four could
findings are listed in the report for Claude to verify.
```

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

kit1 wave 3 review: done, report written. Open: play-test count misses `systestWidgets(` (2, not 30); thumb-batch draft body not shrunk; sync-agents skill copy failure is silent; ke has no self-check; the rest are in the report.

## Delete

- none
