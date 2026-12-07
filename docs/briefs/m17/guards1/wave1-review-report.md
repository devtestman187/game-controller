# guards1 wave1 review: g1 (refusals.dart) and g3 (brief-check worker rule) — report

## Summary

- Verdict: **needs Claude**
- Counts: must 1, should 7, could 1
- 1. `tools/refusals_parse.dart:300` — `grep -e foo /etc/passwd` and `sed -e 's/a/b/' /etc/hosts` are COUNTED: the file operand is exempted as the script.
- 2. `tools/brief-check-workers.sh:12` — `\.\.` matches an ellipsis, so `1 Add the field ...` FAILs as "asks for ...".
- 3. `tools/refusals.dart:265` — `find ... -fls out.txt` (writes a file) is COUNTED; `-fls` is not in the banned list.
- Run here: `bash tools/tests/brief-check-workers-test.sh` → 34 PASS, corpus hits only in r1.md:1 and r1.md:4 (as g3 reports).
- Not run: `tools/tests/refusals-test.sh`, `dart analyze`, `dart format` (see Could not check).

## Findings

- **must** tools/refusals_parse.dart:300 `-e`/`-E` consumes the pattern word but leaves `scriptSeen` false (line 304), so the next operand is exempt as the script: `grep -e foo /etc/passwd` is COUNTED although `/etc/passwd` is outside the tree → when a `-e` value is consumed set `scriptSeen = true`, and add refusals-test cases `grep -e x /etc/passwd` (STOP) and `grep -e x lib/a.dart` (COUNTED).
- **should** tools/brief-check-workers.sh:12 `\.\.` matches any two dots, not only `../` as the brief's step 3 says, so `1 Add the field ...` FAILs with "asks for ..." (no such line is in the four-batch corpus, so the corpus does not show it) → use `\.\./` here (and in the path test on line 28), and add a PASS case with an ellipsis.
- **should** tools/refusals.dart:211 and :265 `-fls FILE` writes a file the way `-fprint` does, but it is in neither `_findBanned` nor the `-fprint` prefix test, so `find lib -fls out.txt` is COUNTED → ban `-fls` (`a == '-fls'`) and add a refusals-test case; g1-report decision 7 gives the same reason for `-fprint*`.
- **should** tools/brief-check-workers.sh:24 and :29 `grep -ob` returns byte offsets, but `${masked:off}` (line 29) and `${masked:0:off}` (line 27) index characters; after a non-ASCII character (a dash or quote in a brief) the token starts 1–2 characters late. `1 — look at the AI folder/other/x.png` with `read: the AI folder/other` gives tok `/AI/other/x.png`, whose folder text is in the read line, so it PASSes. Not run here; depends on the shell locale → compute offsets in characters, or run the check under `LC_ALL=C`, and add a case with a non-ASCII prefix.
- **should** tools/brief-check-workers.sh:12 the brief's step 3 lists `patch` as a command word; the code matches only `patch -…` (`(^|[[:space:]])patch[[:space:]]+-`), so `1 patch the draft` PASSes. g3-report.md does not list this narrowing → match `patch` as a command word, or list the narrowing under the report's decisions.
- **should** tools/brief-check-workers.sh:27 a negation word anywhere earlier on the line exempts a later banned term, so `1 Don't stop. Run git commit the change` PASSes (the prefix holds "Don't"); g3-report.md:64 raises this as a question → split the line at `.` and `;` before the negation test, and add a case.
- **should** docs/briefs/m17/guards1/g3-report.md:83 the Status row says "30 tests green", but the test prints 34 PASS lines (g3-report.md:37 and :54; re-run here). The report also has no `## Summary` block; its first section is at line 3 → correct the row to 34 and add a Summary block.
- **should** tools/tests/brief-check-workers-test.sh:56 and :59–64 seven PASS cases (abs-path-granted, negated-never, negated-do-not, negated-no-print, quoted-in-backticks, plain-add-field, standing-sentence) pass on the old code (g3-report.md:18–24, recorded before the rule existed). The review rule makes that a must; the brief asked for them as negative controls, so I rate it a should → keep them as controls, and add the sentence-split case from the finding above.
- **could** tools/refusals_parse.dart:376 `_climbsOk` STOPs any relative path whose `..` climbs above zero anywhere, e.g. `lib/../x`, while refusals-rules.md:26 says "relative without a leading `..` climb" (which would COUNT it) → match the rule text, or confirm the stricter reading under Decisions.

## Decisions to confirm

- sed `w FILE` and `s///w`, `sort -o`, `uniq IN OUT` write files and are COUNTED, because the rules are silent on them (g1-report.md Q2). A fail-closed guard would STOP them.
- `sed -f FILE` and `grep -f FILE`: the script file is exempt as the first operand (refusals_parse.dart:304), so `sed -f /etc/x lib/a.dart` is COUNTED. Same branch as the must.
- The cd depth carries across `;` and `&&` in one call (refusals_parse.dart:290; g1-report.md Q3).
- `printf a:b`: the drive-letter rule makes `a:` a path and STOPs it (refusals_parse.dart:7; g1-report.md Q4). Intended?
- `cat $FOO/x` is COUNTED: `$FOO` is not a candidate start (refusals_parse.dart:325–330); the rule names only `$HOME` and `${HOME}`. Literal reading; confirm.
- `export` and `env` are matched upper-case only, so `export foo` PASSes though the brief said case-insensitive (brief-check-workers.sh:15; g3-report.md Q2).
- FAIL and HIT lines print the `do:` number, not the file line (brief-check-workers.sh:38; g3-report.md Q1); the brief asked for `HIT <file>:<line>`.
- Any earlier negation exempts a later term (finding above; g3-report.md Q3). The brief's wording allows it; the owner decides whether it is acceptable.
- refusals output: CR printed as `\r` (refusals.dart:189) and `<unreadable denial>` as STOP (refusals.dart:153): the rules are silent (g1-report decisions 11 and 13).

## Could not check

- docs/coding-guidelines.md and docs/review-rules.md were not opened in full; the checks used the worker extract at the top of the prompt.
- `tools/tests/refusals-test.sh` (claimed 16 PASS) was not run; neither was `dart analyze` or `dart format` on tools/refusals*.dart. run.log holds no test or check output for g1 or g3, so the claims are unverified. g1-report.md:66 itself says the analyzer run may not cover tools/.
- tools/refusals.dart:112: `readAsStringSync` on a log with invalid UTF-8 can throw a FormatException, which is not caught there (only FileSystemException at :113), so a broken log could crash instead of printing UNKNOWN. Not run.
- Line width: no line over 120 columns in tools/refusals.dart, tools/refusals_parse.dart, tools/brief-check-workers.sh, tools/tests/brief-check-workers-test.sh or tools/tests/refusals-test.sh (grep).
- The existing brief-check tests (brief-check-test.sh and the rules, pins and testonly tests) were not run.
- The locale effect in the offset finding is inferred from the code, not reproduced.

## Commit message — a draft

guards1 wave1 review: 1 must, 7 should, 1 could in the report

Review of the g1 (refusals.dart) and g3 (brief-check worker rule) jobs; report only.
Must: refusals_parse.dart exempts the file operand after grep -e or sed -e.
Should: find -fls is not banned; the worker rule's \.\. matches an ellipsis,
mixes byte and character offsets, narrows patch and lets an earlier negation
exempt a later term; g3's status row says 30 tests where the run prints 34.
Co-Authored-By: Claude Haiku 5.5 <the noreply address>

## Status row

guards1 wave1 review: done — g1 and g3 reviewed (1 must, 7 should, 1 could); open: fix the must and should findings, run refusals-test.sh and dart analyze on tools/refusals*.dart.

## Delete

- none
