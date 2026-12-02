job: review of the jobs of wave11 (f2 f3) (read-only): check what they committed against the coding guidelines, the review rules and its own brief; write findings only
pub: no
stop: after it.
read: docs/briefs/m17/tune5/f2.md docs/briefs/m17/tune5/f3.md (the briefs: what was asked) · docs/briefs/m17/tune5/f2-report.md docs/briefs/m17/tune5/f3-report.md (what the workers say they did) · docs/coding-guidelines.md · docs/review-rules.md · docs/briefs/m17/tune5/run-findings.md if it exists · the change itself: `git diff <each of> 1a0370871892e747af4b82b8018f706be096b53a..c0146d19d64ecbc1f3a9e2effd6a7a31c0e8af6e` if the command is allowed, otherwise read these files whole: docs/briefs/m17/tune5/f2-report.md docs/briefs/m17/tune5/f3-report.md docs/briefs/m17/tune5/t0b-report.md docs/briefs/m17/tune5/t2a-report.md docs/briefs/m17/tune5/t2b-report.md tools/sim/arrival_test.dart tools/sim/night_sim.dart tools/sim/roadworks_places_test.dart tools/sim/run_sim_v5_test.dart tools/sim/stop_app.dart tools/sim/stop_app_test.dart tools/sim/v5_stats.dart tools/sim/v5_stats_test.dart tools/sim/variants_test.dart 
decide: never stop for a question. You change no code and no document except your report. If something cannot be judged from what you can read, say so in one line under "Could not check".

You are the second pair of eyes on the other workers' jobs of one wave (review each job against its own brief). Claude (the designer) will read only your Summary, then verify the findings it acts on, so be exact and short: a finding Claude cannot find in the file is worse than none.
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
rules: read files with the Read tool; search with the Grep tool or git grep, and show a file with the Read tool or git show (plain grep, cat and echo are refused); name files by the repo-relative paths above, and when a tool needs a full path use the working folder your standing prompt names plus that path, never another absolute path · one command per Bash call: no ; or && chains, no > redirect (to size a diff use git diff --stat) · a refused call is not retried in another form: write `not read: <file>` under "Could not check" and go on · change nothing but your report · no praise, no summary of what the job did · every finding names a file and line you have read · install nothing · leave no scratch file behind
allow: docs/briefs/m17/tune5/wave11-review-report.md
report: docs/briefs/m17/tune5/wave11-review-report.md
