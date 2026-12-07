# wave2 review (d4, d5): report

## Summary

Verdict: small fixes. Counts: must 0, should 1, could 2.

Top findings:
1. Roadmap row 3b still says the one-off rebuild is pending (owner's word, by Dec 20) in its description, Owner and When cells, which contradicts the "done Nov 27" text the d4 job added.
2. Item 10 still leads with "VERIFY where the m16.3 phone APK ... stored durably", though the Old-build APKs row now answers it.
3. The d5 report says "Both real numbers matched the brief", which reads the wrong way round: the brief's citations were the stale ones.

Checked: STATUS.md:158 and :161 hold the quoted texts; the Old-build APKs row exists (system-test-plan.md:36); the other edited lines in system-test-plan.md (21, 101, 226, 249, 253) say what the job claims. The four changed files are inside each job's allow list.

## Findings

- **should** docs/test/system-test-plan.md:181 Roadmap row 3b description still reads "by Dec 20 the one-off rebuild ... (a build plus an upload: owner's word needed)", and its Owner cell says "owner's word", which contradicts the appended "one-off rebuild done Nov 27" → rewrite the description to the open release.yml step only, and set the Owner and When cells to match (or have the owner confirm they stay).
- **could** docs/test/system-test-plan.md:226 item 10 still leads with "VERIFY where the m16.3 phone APK and m16.6 TV build are stored durably", though the same line and the Old-build APKs row (line 36) now answer it → change the lead to a statement of what was verified and where it is stored.
- **could** docs/briefs/m17/docs1/d5-report.md:10 "Both real numbers matched the brief" reads as if the brief's citations were right; they were the stale ones that were changed → reword to "The two citations were stale; they now point to lines 158 and 161."

## Decisions to confirm

- docs/test/system-test-plan.md:181 (d4): the job changed only the last cell and appended text, as the brief said, and left the Owner and When cells and the description stale; the worker flagged this in its own notes. Claude or the owner should decide the wording.
- docs/test/system-test-plan.md:226 (d4): the OPEN status cell now reads "OPEN: `release.yml` APK step on future tags (roadmap 3b)"; this is new wording the brief did not quote, though it follows from item (c).
- docs/briefs/m17/docs1/d5-report.md:10 (d5): the job did not read docs/briefs/templates/COMMON.md, which the brief's read list named. The report says so; confirm whether a docs job needs that read.
- docs/briefs/m17/docs1/d5-report.md (d5): one Edit call was sent as a no-op and rejected; no effect on files.

## Could not check

- docs/briefs/m17/docs1/run-findings.md: does not exist (Read failed), so there is no runner evidence to compare with the reports.
- The facts behind the Old-build APKs row (the Nov 27 date, the GitHub release assets, the archive at the AI folder/old-builds/) and the release.yml line citations (:125-129) were not verified against GitHub, the archive or the workflow file.
- The check outputs claimed in d4-report.md and d5-report.md (tools/mine.sh RESULT ok) were not re-run; this review ran no checks.
- The full git diff of system-test-plan.md was too large to read in one call; I read the changed lines in the current file, not the whole diff.
- Lines outside the changed hunks of system-test-plan.md were not reviewed.
