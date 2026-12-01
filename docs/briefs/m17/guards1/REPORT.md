# guards1 report (STOPPED after wave 2, driver stop for an owner decision)

Range cbf0e612..HEAD. Runner started from a copy (tools/run-live.patch, a copy of run-jobs.sh; removed at the end) so wave 3 could edit the runner. Never exported CHECK_*.

## Jobs
| job | wave | result | turns/min | ladder |
|---|---|---|---|---|
| g1 refusals.dart | 1 | committed 86af1e5b | 56 / 17 | 1 |
| g3 brief-check worker rule | 1 | committed 4e19803a | 33 / 7 | 1 |
| f1 (review must: -e/-f operands, file writers) | 2 | committed beea06d6 | 32 / 9 | 1 |
| f2 (review: ellipsis, byte offsets, negation split, report) | 2 | committed a9b510ea | 44 / 6 | 1 |
| g2 runner + verify-batch | 3 | NOT RUN | - | - |

Tests-first output is in each job report. Wave 1 and wave 2 reviews are in wave1-review-report.md, wave2-review-report.md; wave 1 verdicts in REVIEW-VERDICTS.md. Wave 2 review has 2 must findings (refusals_parse.dart:303 attached `-ex`/`-fFILE`; refusals_files.dart:13 `--expression=`, `-es...` for sed) not yet verdicted or fixed.

## Why stopped
owner decision needed: f1's raw log shows a refused redirect outside the worktree (`bash tools/tests/refusals-test.sh > /tmp/rt.txt 2>&1; ...`). The runner of this batch has no guard yet (g2 builds it), so f1 was committed. Under the standing rule that job stops and is reported; I did not run g2 on top of it.

## Refusals (read from permission_denials; class by the owner's A,A,A rule)
| job | command | class |
|---|---|---|
| preflight | no worker log path printed, no JSON to read | UNKNOWN |
| g1 | cd docs/briefs/...; for f in ...; do cat ... (2 commands) | harmless read |
| g1 | bash tools/tests/refusals-test.sh 2>&1 \| tail -n 20; echo "exit=${PIPESTATUS[0]}" | harmless |
| g1 | dart tools/refusals.dart <fixture> --tree /work/tree \| grep STOP (2 commands, own script, not allow-listed) | harmless run |
| g3 | bash tools/tests/brief-check-workers-test.sh ... echo "EXIT ${PIPESTATUS[0]}" (2) | harmless |
| wave1 review | cd ... && cat g3.md g1.md ... | harmless read |
| wave1 review | grep ...; s='...'; echo "${s:4:1}"; ... (a NAME=value assignment) | variable assignment (env class), harmless |
| wave1 review | wc -l ...; grep ... (refused, flagged by guard only as harmless) | harmless read |
| f1 | dart analyze ...; echo "rc=${PIPESTATUS[0]}"; ... | harmless |
| f1 | bash tools/tests/refusals-test.sh > /tmp/rt.txt 2>&1; echo "exit=$?"; grep -c '^PASS' /tmp/rt.txt; ... | REDIRECT OUTSIDE WORKTREE (stop class) |
| f2 | echo "Add the field ..." \| grep -obiE '...' | harmless read |
| f2 | six commands with `echo "rc=${PIPESTATUS[0]}"` around the brief-check tests | harmless |
| wave2 review | cd docs/briefs/... && cat f2.md ... | harmless read |
| wave2 review | t(){ bash -c '...' ; ... } and 2 more `bash -c '. <(git show ...)'` probes | nested shell/process substitution (git show only, no write); not a write class, listed for the owner |

By class: redirect outside worktree 1 (f1); write/delete/move/git-write/sed -i 0; NAME=value 1 (review); harmless or other 15 (reads, PIPESTATUS expansion, own script runs, bash -c probes); UNKNOWN 1 (preflight, no log path).
Read with tools/refusals.dart itself (dogfood): it STOPs the harmless `${PIPESTATUS[0]}`, `for` loops and `dart tools/x.dart` cases, so under the parked rule about half of these jobs would park. That is the rate the spec warned about.

owner: none yet (f1 stop needs an owner decision).

## Not done
g2 (runner use of refusals, P5, verify-batch checks); MUTATIONS.md; full check; batch-close; STATUS line; tracker (none). Release notes (RELEASE-NOTES.md): no tester-visible change.
