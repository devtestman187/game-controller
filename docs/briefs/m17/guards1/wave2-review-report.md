# guards1 wave 2 review (f2, f1)

## Summary

- Verdict: needs Claude.
- Counts: 2 must, 3 should, 3 could.
- 1. `grep -ex /etc/passwd` and `grep -f/etc/x lib/a.dart` are COUNTED: attached `-e`/`-f` forms are not seen, so the file word is taken as the pattern.
- 2. `sed --expression='1w /etc/x' lib/a.dart` is COUNTED: the write is in an attached or long script form that `_sedScripts` does not read.
- 3. f2 says `dots-ellipsis` passes on the old code; by reading the old `\.\.` alternative FAILs `1 Add the field ...`, so the f2 "did not reproduce" finding needs a re-run.

## Findings

- **must** tools/refusals_parse.dart:303 `-ex` / `-fFILE` (attached short options) do not set `patternNext`/`scriptSeen`, so the next plain word (`/etc/passwd`) is taken as the pattern and never path-checked; `grep -ex /etc/passwd` is COUNTED, not STOP → also treat a letter-attached `-e`/`-f` value (and `--regexp=`, `--file=`) as the pattern or file, so the following word is judged, and add the case to tools/tests/refusals-test.sh.
- **must** tools/refusals_files.dart:13 `_sedScripts` only recognises exact `-e` and `-f`; `sed --expression='1w /etc/x' lib/a.dart` and `sed -es/a/b/w/etc/x lib/a.dart` never reach `_sedWrites` (the script is taken as `lib/a.dart`), so the file write is COUNTED (brief Hole 2 says STOP) → read the `--expression=` and attached `-e…` forms as scripts, or STOP on any sed option not in a known exact list, and add both as STOP cases.
- **should** tools/tests/brief-check-workers-test.sh:65 f2-report.md Question 1 and "Summary" say `dots-ellipsis` passes on the old code; by reading, the old `\.\.` alternative (old tools/brief-check-workers.sh line 13) hits `...` and FAILs `1 Add the field ...`, so the new case may be a valid red-first test and the claim is wrong → run the case against `git show ca5d9545:tools/brief-check-workers.sh` and correct f2-report.md.
- **should** docs/briefs/m17/guards1/g3-report.md:15 and :47 and :89 still say 34 checks (line 9 and the Status row say 39) → change the three lines to 39 and name the 5 added cases.
- **should** docs/briefs/m17/guards1/refusals-rules.md:20 rule 4 lists only `-fprint` for find and no sed write, sort or uniq limit; :22 rule 6 says any word after `-e`/`-E` is exempt, which the code no longer does for the next plain word → Claude to update the rules file (the brief said no change, so this is for Claude to decide).
- **could** docs/briefs/m17/guards1/f1-report.md:21 says refusals.dart is 308 lines and refusals_files.dart 108; `wc -l` gives 309 and 111 → correct the two counts.
- **could** tools/brief-check-workers.sh:43 `${text:0:120}` now slices bytes inside the C-locale function, so the FAIL text can end in half a UTF-8 character (f2 Question 4) → cut characters outside the `LC_ALL=C` scope, or accept and say so.
- **could** tools/brief-check-workers.sh:37 `grep -qF -- "$folder"` is a substring test, so `read: the AI folder/other-game` grants `the AI folder/other/x.png` → match the folder as a whole path segment (may predate this wave).

## Decisions to confirm

- f2: negation now ends at `. ` or `;`, which turns `cityS1/s1phone` and `hud4c/r` into HITs; the owner should decide whether to fix those briefs or exempt them.
- f2: `local LC_ALL=C` is the byte-slice fix for Finding 2; it is unproven in a UTF-8 shell, so the non-ASCII cases do not show it works.
- f1: an uppercase `W` is STOP as a file writer (f1 Question 5); the brief named only `w`.
- f1: any short option cluster containing `o` is STOP for sort (`_checkSort`), which may stop harmless clusters.
- f1: `sed -f FILE` does not STOP, so a write in that script is not seen (f1 Question 2).

## Could not check

- Running the old rule on `1 Add the field ...` (the shell refused the process-substitution command), so the dots-ellipsis result is by reading only.
- The non-ASCII byte fix in a UTF-8 shell (not run).
- f2's counts for the other brief-check tests (pins 4, main 10, testonly 6) and f1's "37 PASS lines": run.log has no test output for these.
- `tools/mine.sh` and `dart analyze` results: not run (review job, no changes).
- Function lengths and the full `docs/coding-guidelines.md` text were checked against the worker extract only.

## Commit message — a draft

(none: this is a review report; no commit)

## Status row

(none: this is a review report)

## Delete

- none
