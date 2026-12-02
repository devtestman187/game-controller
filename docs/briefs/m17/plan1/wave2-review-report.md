## Summary

- Verdict: small fixes
- Counts: must 0, should 2, could 3
- Top 3:
  1. "emu1" (docs/test/system-test-plan.md:224, :233) is used in the plan but defined in no document.
  2. "the gate" (docs/test/system-test-plan.md:224, :233) is undefined and collides with the game term "gate winner" (:112).
  3. "test/systest" (docs/test/system-test-plan.md:222, :224) has no package path; it is packages/party_host/test/systest.
- Checked: the diff (2 files, 64 insertions) against p2.md; section 0 still "None yet" (line 12); both new rows have 5 cells; line numbers in p2-report.md match the file.
- Docs-only job: no Dart, so no tests were required. Tests-first is exempt in p2.md.

## Findings

- **should** docs/test/system-test-plan.md:224 "emu1" is not defined in any doc (it appears only in this plan, p2.md and p2-report.md) → define it in one line where first used (the emulator host, its owner), or link to where it is defined.
- **should** docs/test/system-test-plan.md:224 "the gate" records the emulator-blocked result, but no gate is named; line 112 uses "gate" for a game term → name the batch review gate (or the check) explicitly on first use in this paragraph.
- **could** docs/test/system-test-plan.md:222 "test/systest" has no package path; the folder is packages/party_host/test/systest → write the full repo-relative path at :222 and :224.
- **could** docs/test/system-test-plan.md:224 "the full check" is not the name used in the table (line 230 "Uncached check" = tools/check.sh) → use the table's name, or say "the full check (tools/check.sh)".
- **could** docs/test/system-test-plan.md:233 the Who value "verify" (line 232) and "agent, after emu1" are roles not defined in this doc → add a link to the role list or define them in the section 6 intro.

## Decisions to confirm

- Placement: the two paragraphs sit after the whole paragraph that holds "The per-build list below is the target.", not directly after that sentence as p2.md item 2 says. The sentence ends a paragraph that continues, so this is the safer reading; the worker disclosed it. Owner to confirm.

## Could not check

- docs/briefs/m17/plan1/run-findings.md: does not exist; no runner evidence was available for p2.
- docs/coding-guidelines.md: not read in full; the worker extract in the prompt was used. No Dart file changed, so the code rules do not apply.
- docs/review-rules.md: read in full. Part A self-checks are marked "not applicable" by the worker; that is correct for a docs-only change.
- tools/mine.sh "RESULT ok" (p2-report.md, Checks): not re-run, because this job is read-only.
- Whether "emu1" and "the gate" match the owner's Dec 2 wording elsewhere: no owner note beyond p2.md was read.
