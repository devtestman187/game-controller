# running-thumb-batch SKILL.md: draft change (m17 rec1 c5)

Target: `.claude/skills/running-thumb-batch/SKILL.md` at f0fc47ac. Applied by the owner; this draft changes nothing under `.claude/`.

Each block gives the current line (`old:`) and its replacement (`new:`). `insert after :<n>` adds a new line after that line. Commit wording follows docs/driver-kit.md section 11.

### :32
old:
```
   - Commit the briefs by named paths.
```
new:
```
   - Commit the briefs with `tools/commit-record.sh <named paths>`.
```

### :50
old:
```
   - Generate REPORT.md's counts and job table with `bash tools/batch-report.sh <dir>`, and close with `bash tools/batch-close.sh <dir> --run-check`.
```
new:
```
   - Generate REPORT.md's counts and job table with `bash tools/batch-report.sh <dir>`, and close with `bash tools/batch-close.sh <dir> --run-check`; batch-close's records go through `tools/commit-record.sh <named paths>`.
```

### :59
old:
```
   - Never commit a job by hand. Park it and re-run it through the runner.
```
new:
```
   - Never commit a job by hand. Park it and re-run it through the runner.
   - Never git add or git commit directly; never chain a commit with other commands.
```

### insert after :59 (M5)
new:
```
   - A refused record commit PARKs the batch; the owner decides a script or permission fix; no re-run by gates or main.
```

### :63
No change: the line has no commit wording.

### :64
old:
```
   - Minor: `docs/code-health.md`.
```
new:
```
   - Minor: `docs/code-health.md`; that record commits through `tools/commit-record.sh <named paths>`.
```

### :66
No change: the line has no commit wording.

### :67
old:
```
   - Append tracker rows (notes), update the STATUS.md "Resume here" line, and commit by named paths only.
```
new:
```
   - Append tracker rows (notes), update the STATUS.md "Resume here" line, and commit by `tools/commit-record.sh <named paths>` only.
```

### insert after :81
new:
```
- git add and git commit by hand, any chained commit, `bash tools/commit-record.sh` or an absolute path
```

### :88
old:
```
At batch start write `<dir>/RELEASE-NOTES.md` covering everything since the last release tag, with this batch's planned items marked "(in progress)". Commit it with your first commit. At the end, rewrite it to what actually landed.
```
new:
```
At batch start write `<dir>/RELEASE-NOTES.md` covering everything since the last release tag, with this batch's planned items marked "(in progress)". Commit it with `tools/commit-record.sh <named paths>` as your first commit. At the end, rewrite it to what actually landed.
```

### :98
old:
```
Full detail is in kit section 12. Write the full report to `docs/briefs/<milestone>/<batch>/REPORT.md` and commit it. It covers: commits; jobs with turns and minutes; ladder level; findings real, fixed and deferred; the check.sh result; job-metrics and agent-cost lines; tracker and STATUS updates; "Fixed, unverified" items; the Proposed lessons count; your call count and each waiter's; wall time. Over 1 hour, add a 5-line improvement analysis. verify-batch.sh fails without it.
```
new:
```
Full detail is in kit section 12. Write the full report to `docs/briefs/<milestone>/<batch>/REPORT.md`; the runner job commits it. It covers: commits; jobs with turns and minutes; ladder level; findings real, fixed and deferred; the check.sh result; job-metrics and agent-cost lines; tracker and STATUS updates; "Fixed, unverified" items; the Proposed lessons count; your call count and each waiter's; wall time. Over 1 hour, add a 5-line improvement analysis. verify-batch.sh fails without it.
```

### :100
old:
```
An inline batch (no runner) still writes `<batch>/run.log` with the `full check:` line, and commits in range.
```
new:
```
An inline batch (no runner) still writes `<batch>/run.log` with the `full check:` line, and commits its records through `tools/commit-record.sh <named paths>`.
```
