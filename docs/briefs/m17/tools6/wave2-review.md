job: review of the jobs of wave2 (k6 k1 k5) (read-only): check what they committed against the coding guidelines, the review rules and its own brief; write findings only
pub: no
stop: after it.
read: docs/briefs/m17/tools6/k6.md docs/briefs/m17/tools6/k1.md docs/briefs/m17/tools6/k5.md (the briefs: what was asked) · docs/briefs/m17/tools6/k6-report.md docs/briefs/m17/tools6/k1-report.md docs/briefs/m17/tools6/k5-report.md (what the workers say they did) · docs/coding-guidelines.md · docs/review-rules.md · docs/briefs/m17/tools6/run-findings.md if it exists · the change itself: `git diff <each of> 7e284afb64d41233c93c6e081bc683ebaf419fa8..353f676a900e857388a682ec4f080d71593e596b` if the command is allowed, otherwise read these files whole: docs/briefs/m17/tools6/k1-report.md docs/briefs/m17/tools6/k5-report.md docs/briefs/m17/tools6/k6-report.md tools/check.sh tools/run-guard.sh tools/run-refusals.sh tools/run-stop.sh tools/run-wave.sh tools/tests/run-stop-test.sh tools/tests/run-wave-refusals4-test.sh tools/tests/verify-batch-test.sh tools/verify-batch.sh 
decide: never stop for a question. You change no code and no document except your report. If something cannot be judged from what you can read, say so in one line under "Could not check".

You are the second pair of eyes on the other workers' jobs of one wave (review each job against its own brief). Claude (the designer) will read only your Summary, then verify the findings it acts on, so be exact and short: a finding Claude cannot find in the file is worse than none.
Files you may read, all inside this worktree and named relative to it: docs/briefs/m17/tools6/k6.md k1.md k5.md and their -report.md files in that folder, docs/coding-guidelines.md, docs/review-rules.md, tools/check.sh, tools/run-guard.sh, tools/run-refusals.sh, tools/run-stop.sh, tools/run-wave.sh, tools/verify-batch.sh, tools/tests/run-stop-test.sh, tools/tests/run-wave-refusals4-test.sh, tools/tests/verify-batch-test.sh. Read only paths inside this worktree; never build a path to the jobs folder yourself. Quote line numbers only from the lines you read.

1. **Guidelines** (docs/coding-guidelines.md): go through the changed files against each rule: size and function length, names, layers and platform rules, error handling, leftovers (prints, TODOs, commented-out code, scratch files), magic numbers, clocks and timers, text and strings.
2. **Review rules** (docs/review-rules.md, parts A and B): every host setup; when kept state starts and ends; how a new state combines with the others (pause, party night, reconnect); staying in the job's folder; stopping rather than overstepping. Check the report's self-check lines against the code: is each claim true?
3. **The brief**: is every numbered item done? Is anything built that was not asked for? Is every "Decisions" entry safe, and is any decision hidden (made but not listed)?
4. **Tests** (the runner's evidence beats the report's claim; a new test that passes on the old code is a **must**): does each new behaviour have a test that would fail without it? Any test that asserts nothing, repeats another, or tests the mock? Entries about this job in run-findings.md ("passes on the old code") count as findings.
5. **Docs**: do the documents the job touched say what the code does?

in the report, in this order and nothing else:
- `## Summary` (at most 12 lines): one line with the verdict (`clean`, `small fixes` or `needs Claude`), then the counts by severity, then the three findings that matter most.
- `## Findings`: one bullet each, most severe first, in exactly this shape: `- **<must|should|could>** <file>:<line> <what is wrong, in one sentence> → <the fix, in one sentence>`.
- `## Decisions to confirm`: the job's decisions that Claude or the owner should look at, one line each with why.
- `## Could not check`.
rules: change nothing but your report · no praise, no summary of what the job did · every finding names a file and line you have read · install nothing · leave no scratch file behind
allow: docs/briefs/m17/tools6/wave2-review-report.md
report: docs/briefs/m17/tools6/wave2-review-report.md
