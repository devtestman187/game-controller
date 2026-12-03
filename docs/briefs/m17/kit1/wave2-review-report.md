# wave2 review: k5 (brief-check dirty-target)

## Summary

small fixes
- Counts: must 1 · should 1 · could 5
- 1. Case 12 passes on the code before the rule (no WARN is printed at all), so it cannot show the rule works (must).
- 2. dirty_check adds a second rule to tools/brief-check-imports.sh, against one responsibility per file (should).
- 3. The report says tools/brief-check-imports.sh is 69 lines; the diff puts it at 70.

## Findings

- **must** tools/tests/brief-check-test.sh:149-152 case 12 (`none 'WARN dirty-target'` on dirty-named) passes on the code before the rule, since no WARN exists there; the k5 red run's "other 13 cases passed" shows it → add a second shared path that w2 does not name (e.g. `lib/b.dart` in both allow: lines of tools/tests/fixtures/brief-check/dirty-named/batch) and assert `exact 'WARN dirty-target w2: lib/b.dart'` in case 12, so the case fails on the old code.
- **should** tools/brief-check-imports.sh:54-70 `dirty_check` is a second rule in a file whose header says it is the test-imports rule, against the one-responsibility-per-file rule; the 80-line test the job used does not override it → move `dirty_check` to tools/brief-check-dirty.sh (the k5 brief's allow: names it) and add that file to the source list in tools/brief-check.sh.
- **could** tools/brief-check-imports.sh:1-2 the new header sentence breaks mid-clause ("...the job" / "# allows ...") → rejoin lines 1-3 at 120 columns.
- **could** tools/brief-check-imports.sh:5-6 the header's "Uses fail, allow_covers, field and the per-job tmp files" omits `warn`, `jobs` and `job_wave`, which dirty_check uses → add them to that list.
- **could** tools/brief-check-imports.sh:62 and :67 the flag `hit` is not a question (house rule: booleans ask a question) → rename to `is_shared`.
- **could** docs/briefs/m17/kit1/k5-report.md:63 "Nothing is staged or committed" is no longer true: b26d5027 holds the five files and the report → drop the line or name the commit.
- **could** docs/briefs/m17/kit1/k5-report.md:29 says tools/brief-check-imports.sh is 69 lines; the hunk `@@ -49,3 +50,21 @@` in the diff puts the new file at 70 lines → correct the count.

## Decisions to confirm

- dirty_check sits in tools/brief-check-imports.sh, justified by a self-set 80-line limit; the one-responsibility rule is the guideline (see the should finding).
- Matching is exact string equality: a folder allow (`lib/`) in w1 and a file inside it (`lib/a.dart`) in w2 is not flagged (k5 report question 1). The rule as briefed is exact; the owner decides whether the gap matters for kit1.
- The job's own report path is skipped; that is listed in the report and matches the brief.
- Test 12 fixture (`dirty-named`) is the brief's exact fixture; the must fix adds a file to it, which the brief did not ask for. Claude decides.

## Could not check

- Did not run tools/tests/brief-check-test.sh or brief-check-workers-test.sh (read-only job); the red line, the 14/14 count and the rc/WARN expectations are verified by reading only. The 14 is consistent: 14 `report "` calls in the test file.
- tools/brief-check.sh total line count (318) not checked; only its diff hunk and the job loop were read.
- run.log has k5 entries (two runs; the second committed b26d5027) but no red-run output; run-findings.md has no k5 entry.
- tools/apply-job.sh:196 has a `dirty-target` check per docs/briefs/m16/process4/wave2-review-report.md (an older doc); not read, so a name clash with the new WARN is unverified.
- docs/driver-kit.md:47 describes the `dirty:` field and the WARN consistently with the code (read via grep only).

## Commit message

Review of k5 (brief-check dirty-target): no code change

Report only, written to docs/briefs/m17/kit1/wave2-review-report.md. Findings: a must
on the dirty-named case, which passes without the rule, and a should on the second rule
in brief-check-imports.sh. The k5 job itself is not changed by this review.

## Status row

k5 reviewed: small fixes open (must: case 12 passes on the old code; should: dirty_check in brief-check-imports.sh; five could-fixes incl. the report's 69-line count). Open: Claude to decide the must fix and the folder-vs-file overlap gap (k5 question 1).

## Delete

- none
