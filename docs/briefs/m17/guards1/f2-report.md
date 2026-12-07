# guards1 f2 report: brief-check worker rule, three wave 1 review findings

## Summary

- Changed the worker rule in `tools/brief-check-workers.sh` for the three findings. Added 5 cases to `tools/tests/brief-check-workers-test.sh`. Fixed the count and the Status row in `g3-report.md`.
- Finding 1 (`..` anywhere): the path test now matches `../` only. `1 Add the field ...` PASSes; `1 look at ../x/shot.png` FAILs (rc 1, `FAIL worker j`).
- Finding 1 did not reproduce as written: `1 Add the field ...` already PASSed on the old code in this shell (case `dots-ellipsis`, rc 0).
- Finding 2 (byte offsets vs characters): `workers_check` now declares `local LC_ALL=C`, so `grep -ob` offsets and the `${var:off}` slices both count bytes. Fixed, unverified: the non-ASCII cases (`non-ascii-no-read` FAIL, `non-ascii-read` PASS) gave the same result on the old code, so this shell does not show the bug.
- Finding 3 (negation earlier on the line): a negation counts only after the last `. ` or `;` before the match. `1 Don't stop. Run git commit the change` FAILs (`sentence-break`). The old code gave rc 0 for it, so this is the one new case that failed before the fix.
- The standing sentence (`standing-sentence`) still PASSes: every term follows `Never` with no break.
- Test run before the fix: 38 of 39 PASS; the only FAIL was `sentence-break (rc 0)`.
- Test run after the fix: 39 of 39 PASS; `real k1/k2/k6` PASS; `corpus: done`.
- Other brief-check tests after the fix: pins 4 passed, rules no FAIL lines, main 10 passed, testonly 6 cases 0 failed.
- `bash -n tools/brief-check-workers.sh`: ok.
- Corpus: 4 HITs. Two are new with the sentence rule (`cityS1/s1phone` do line 1, `hud4c/r` do line 1). Not changed; see Questions.
- Decision: kept the fix in the rule file. Negation is per sentence, as the brief says; `;` is a break too, as the brief says.

## Files changed

- `tools/brief-check-workers.sh`: `WORKER_WORDS` path alternative `\.\.` becomes `\.\./`; the negation test reads only `${before##*. }` where `before` has `;` turned into `. `; `local LC_ALL=C` with a comment; the header comment wraps and says a negation counts in its sentence.
- `tools/tests/brief-check-workers-test.sh`: five `case_` lines after `standing-sentence`: `dots-ellipsis` (PASS), `parent-path` (FAIL), `non-ascii-no-read` (FAIL), `non-ascii-read` (PASS, `read: the AI folder/other`), `sentence-break` (FAIL).
- `docs/briefs/m17/guards1/g3-report.md`: a `## Summary` block as the first section; the Status row says 39 checks (the 34 of g3 plus 5 from f2).
- `docs/briefs/m17/guards1/f2-report.md`: this file.

## Tests first

Five new cases were added before the rule was changed, and the test was run once (output above: only `sentence-break` FAILed, rc 0). The other four new cases passed on the old code. They are negative controls for the rule's parts that were already right, so they are not a red-first proof.

## Self-check (review-rules part A)

1. Host setups: not applicable; this is a bash rule with no app host.
2. Kept state: none; the rule holds no state between briefs (the `before` and `tok` variables are local to the function).
3. Combination with other rules: the other brief-check tests (pins, rules, main, testonly) run after the change and pass.
4. Folder: all edits are in the allow list.
5. Stop: nothing stopped.
6. Look: not applicable.

## Hand-over

Four files changed as above. The worker rule now matches `../` only, slices in bytes, and reads negation per sentence. Two corpus briefs now HIT; the owner decides on them.

## Commit message — a draft

brief-check worker rule: `../` only, byte slices, per-sentence negation

Finding 1: the path test matched `..` anywhere; it now matches `../` only, so an ellipsis is not a path.
Finding 2: `grep -ob` counts bytes and the shell sliced characters; the rule slices in bytes (LC_ALL=C), so
the negation prefix and the token start at the same byte. Not reproduced in this shell; the fix is by reading.
Finding 3: a negation counts only after the last ". " or ";" before the term, so an earlier "Don't" does not
exempt a later "git commit".
Tests: five new cases in brief-check-workers-test.sh (39 checks); the sentence-break case failed before the fix.
Two real corpus briefs (cityS1/s1phone, hud4c/r) now HIT through the sentence rule; left as they are.
Co-Authored-By: Claude Haiku 5.5 <the noreply address>

## Status row

guards1 f2: done — worker rule matches `../` only, slices in bytes, negation per sentence; 39 checks green (5 new; sentence-break failed before the fix). Open: the non-ASCII fix is unverified in a UTF-8 shell; corpus briefs cityS1/s1phone and hud4c/r now HIT and need a decision.

## Questions

1. Finding 1's example `1 Add the field ...` PASSed before the fix in this shell. Which line did the review see that FAILed? Send it and I will add it as a case.
2. Finding 2 did not reproduce: the non-ASCII cases gave the same result before and after. Can someone run the test file in a UTF-8 shell to confirm the byte slicing?
3. `cityS1/s1phone` do line 1 and `hud4c/r` do line 1 HIT now, because a `. ` or `;` break ends the negation word's reach. Should these briefs be fixed, or should the rule exempt them?
4. The FAIL message truncates with `${text:0:120}`, which is now bytes (C locale), so a non-ASCII character can be cut in half. Use `cut -c1-120` if you want characters.
5. `g3-report.md` still says "34 checks" in its Files changed and Tests lines (lines 5 and 79). Only the Status row was corrected, as the brief asked.
6. `tools/mine.sh` reported `ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested`: none of the touched files is Dart, so it checked nothing here.

## Delete

- none
