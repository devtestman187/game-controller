# d1 report: system-test-plan.md brought up to Dec 2

## Summary

Docs-only job (tests-first exempt: docs only). Status box, roadmap ticks and section 6 cadence note updated from the quoted sources. No rule, no Q6 line, no new test, and no tick on S2, L1, L2, L3, goldens, emulator or Pixel Tablet. No run-log row for any suite run. `tools/mine.sh` ran: RESULT ok (0 files formatted, 0 packages analyzed, 0 tested; the change is Markdown only, so nothing to format or analyze).

Decisions:
- "Last updated" keeps the m17 branch mention, drops the base sha, and drops "owner answers recorded the same day" (that note belongs to Nov 27, so it would be false for Dec 2).
- "Built since Nov 27" is a new row in the status box (a table cannot hold a free line). Items are the seven quoted Resume lines (:3, :4, :6, :8, :10, :11, :13). No shas, no names, no costs.
- Next step: the text before "Open gaps:" is replaced by "see the Resume line at the top of docs/briefs/m17/STATUS.md." I added the period so the sentence ends before "Open gaps:".
- Roadmap row 3b ticked [x] because the brief says to tick it per the state table row "Old-build APKs ... done Nov 27". See question 1: other parts of the plan still say no APK exists.
- Run log: one row dated 2026-12-02, trigger "docs update", components "not applicable", result "no suite run".

## Changed lines (docs/test/system-test-plan.md)

- Status box, "Last updated": now `2026-12-02 (branch m17)`.
- Status box, "Current phase": now `M17b: City Rush build batches; live state in docs/briefs/m17/STATUS.md`.
- Status box, "Next step": text before "Open gaps:" replaced with the Resume-line pointer; "Open gaps:" and everything after it unchanged.
- Status box, new row "Built since Nov 27": seven items from STATUS.md Resume lines :3, :4, :6, :8, :10, :11, :13.
- "Last full system run": unchanged (None yet).
- Section 5 roadmap, row 2 (emulator probe): Done `[ ]` -> `[x]`.
- Section 5 roadmap, row 3b (old Android builds): Done `[ ]` -> `[x]`.
- Section 6 Cadence: new paragraph after the "Full system suite" paragraph: the per-build list is the target; today only `tools/check.sh` (uncached) and the S1 systest tests run per build.
- Run log: new row 2026-12-02 "docs update", no suite run.

State table rows S1, cityS1, S3, probe and Old-build APKs already said done; no change was needed there.

## Self-check (review-rules part A)

1. Host setups: not applicable (docs only).
2. Kept state: not applicable.
3. Combinations with pause, away, dropped link, leave: not applicable.
4. Stayed inside the two allowed files.
5. No overstep; the conflicts below are named, not fixed.
6. Looks: not applicable.

## Questions

1. Roadmap 3b is ticked, but the same file still says no old APK exists: section 0 Q7 ("no APK exists today ... Old Android builds are NOT kept today"), section 2 row "Old app vs new app pairing" (blocked, no m16.3 APK), section 7 item 10 ("OPEN: owner's word needed by Dec 20"), and section 8 "Still open" (the Dec 20 rebuild and upload). The state table row says "done Nov 27" with APKs attached to the GitHub releases. Either the state table or those rows is wrong. I did not change the rows (outside the brief's list). Please confirm which is true.
2. Roadmap 3b also covers the `release.yml` step that attaches APKs on future tags. The state table does not say that step is done. The tick follows the brief, but the step may not exist yet.
3. The status box "Owner decisions pending" row still says "the Dec 20 action is cleared". That depends on question 1.
4. Should "Built since Nov 27" stay a table row, or move to a plain line above the table?

## Suggestions

- Once question 1 is settled, a short follow-up job could make sections 0, 2, 7 and 8 agree with the state table.
- Consider adding the tools6 Resume line (STATUS.md:1) to "Built since" at the next update; the brief's quoted list did not include it, so I left it out.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

docs: bring system test plan status up to Dec 2

Status box: last updated, current phase, next step (points at the STATUS
Resume line) and a "Built since Nov 27" row from the Dec 1 and Nov 30 reports.
Roadmap rows 2 and 3b ticked per the state table (probe and old-build APKs done).
Section 6 notes that only the uncached check and S1 systest run per build today.
Run log: one docs-update row, no suite run. No rule or Q6 change.

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

M17 system test plan (docs1 d1, Dec 2): status box and roadmap brought to Dec 2; done: S1, cityS1, S3, emulator probe, old-build APKs (roadmap 2 and 3b ticked); open: S2, L1 goldens, L2, L3 Pixel Tablet, L4, iPad lock, and the Dec 20 APK conflict in sections 0, 2, 7 and 8 (owner's word needed).

## Delete

- none
