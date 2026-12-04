# rec1 review verdicts (driver, fix as you go)

## wave 1 (wave1-review-report.md)
- must 1, tools/commit-record.sh index mode 100644 - invalid as a must - settled by main (spec open point 5: no V1 check; the mode is reported in the hand-back as a fact). On this Windows checkout Git Bash runs a `#!` script whatever the index mode, so the call works here; a 100755 mode would need a git write by the owner. Open item for main, closed for the batch.
- must 2, tools/tests/commit-record-test.sh:78 "origin refs unchanged" passes with the script absent - minor - docs/code-health.md (the no-push grep case and the happy path already fail without the script). closed.
- should 3, only $1 checked against docs/briefs/m17/<batch>/, `..` passes - invalid for c1 - c2's scope (path rules for every argument, `..` refused, a second path outside the set refused); c2 brief already covers it.
- should 4, c1-report.md:33 "fresh mktemp -d" wording - trivial - report is history; the correct reading is "one mktemp -d tree, one repo per case". Not edited.
- should 5, c1-report.md:73 "refuses the bash call forms" - trivial - only the absolute `bash <path>` form is refused; `bash tools/commit-record.sh` is the stated limit (script header :4-5, spec open point 2). Not edited.
- could 6, tools/tests/commit-record-test.sh:121 redirect covers chmod, not cp - minor - docs/code-health.md.
- driver note (not in the review): the test chmods its copy (+x) where the spec asked for "the committed mode of the copied script"; a no-op on this Windows checkout, so the call-form proof holds here. Open item for main with must 1.
- refusal (wave 1): the wave-1 reviewer's `git ls-tree` was refused (a read-only git command not on the worker allow list); per the read policy recorded, not a stop of the batch. REFUSALS.md has a STOP row for wave1: needs an `owner:` line before verify-batch.sh passes (owner question in the hand-back).

## wave 2 (wave2-review-report.md)
No fix job is possible in rec1: the only git write allowed is the one brief commit (Q30), so a new f<n> brief could not be committed and the runner stops on an uncommitted brief (run-jobs.sh:306). Code findings therefore go to code-health and to main as open items. The driver read the script (tools/commit-record.sh:19-91): every rule the findings name is implemented; the gaps are in tests and comments.
- must 1, commit-record-paths-test.sh:139: no refusal case for "a named file alone, no batch path" (rule at tools/commit-record.sh:64) - minor (test gap; the rule is in the code) - docs/code-health.md; open item for main and V1. closed.
- must 2, commit-record-paths-test.sh:147: the tracked-deleted accept case also passes on c1 - invalid as a must - it guards preserved behavior, which the spec asks c2 to accept; a never-tracked missing path is refused by the "does not exist" case. closed.
- should 3, tools/commit-record.sh:3 header says "no -f" though :75 force-adds run.log - minor - docs/code-health.md (a .sh edit has no commit route here); open item for main.
- should 4, tools/commit-record.sh:2,7 header still names c1 and documents only batch paths - minor - docs/code-health.md (same).
- should 5, no accept case for STATUS.md or flash-lessons.md - minor - docs/code-health.md (exact-string compare at :58-59, read by the driver).
- could 6, c2-report.md:54 "five files" (four) - trivial - report is history; not edited.
- could 7, c2-report.md:20 empty-segment refusal not named - trivial - not edited; the `//` refusal is a safe extra (tested, test line 102).
- decision: run-jobs.sh save() still `git add -A -f` - c3's job (wave 3).

## Re-derived after Q33 (owner, Dec 3)
- wave 1 must 1 (mode 100644) rested on the reviewer's `git show --summary 2035f88e`, a workaround after a refused `git ls-tree` (breach, flash-wave1-review.log:16). Re-derived without it: `git ls-files -s tools/commit-record.sh` at 07bee01e = `100644 e920b54a... 0` (driver read; core.filemode false). The finding holds; per Q32 condition (2) f1 sets +x.

## wave 3 (f1 f2; wave3-review-report.md): 0 must, 4 should, 2 could
- should 1, f2-report.md:27 says the STUB_RECORD_FAIL=1 path is exercised by the wave refusal cases; only run-wire-record-test.sh:76 sets it - trivial - the report is history; the refusal path is covered by run-wire-record-test.sh (PASS 45 s in the wave-3 check). Not edited.
- should 2, f1-report.md:33-36 lacks whole-file seconds - closed - the runner's full check gives them (tools.log 134852): process3-fix1 32 s, run-base 34 s, run-gate 50 s, run-limits-wire 39 s, run-stops 282 s.
- should 3, f1-report.md:27 no clean red line for run-stops - closed by the owner (Q37: "Run-stops' before-run is not shown; accepted").
- should 4, run-stops-test.sh about 240 s over the brief's 120 s - closed by the owner (Q36: run-stops falls under its committed 420 s; Q37: worker runs included); 282 s in the check; the speed-up is on docs/code-health.md (Q36 item).
- could 5, f1-report.md:15 cites chmod :76, the line is :82 - trivial - not edited.
- could 6, run-stops-test.sh:75 heredoc vs printf style - trivial - left as is (correct).
