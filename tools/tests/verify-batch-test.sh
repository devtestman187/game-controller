#!/usr/bin/env bash
# Tests tools/verify-batch.sh on a temp repository: a good batch passes (tracker rows read from
# JSON files, untracked churn ignored); each check fails alone when its input is wrong (foreign commit
# identity, failed or missing full-check line, a dirty non-churn file, a tracker status that differs
# from the claim, a missing REPORT.md, a STATUS block that does not name the tip); the tip that edits STATUS.md may name
# its parent; no tracker input is a SKIP, not a FAIL; bad arguments exit 2.
#
#   bash tools/tests/verify-batch-test.sh
# Prints PASS <case> / FAIL <case> and exits 1 if any case failed.
set -u
root="$(cd "$(dirname "$0")/../.." && pwd)"
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/verify-batch-test-XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT
fails=0
out="$tmp/out.txt"
r="$tmp/repo"
mkdir -p "$r/docs/briefs/m1/b1" "$r/docs/design" "$tmp/rows"
git -C "$r" init -q
export GIT_AUTHOR_NAME=devtestman187 GIT_COMMITTER_NAME=devtestman187
export GIT_AUTHOR_EMAIL=347253452+devtestman187@users.noreply.github.com
export GIT_COMMITTER_EMAIL=347253452+devtestman187@users.noreply.github.com
git -C "$r" commit -q --allow-empty -m base
base="$(git -C "$r" rev-parse HEAD)"
echo "x" > "$r/a.txt"; git -C "$r" add a.txt; git -C "$r" commit -q -m work
work="$(git -C "$r" rev-parse --short=8 HEAD)"
echo "2026-11-24 10:00:00 full check: All checks passed (13 suites, 5 s, uncached)" > "$r/docs/briefs/m1/b1/run.log"
echo "# Report" > "$r/docs/briefs/m1/b1/REPORT.md"
printf '**Resume here (b1, Nov 24):** done at %s.\n\nother\n' "$work" > "$r/docs/briefs/m1/STATUS.md"
git -C "$r" add docs; git -C "$r" commit -q -m wrap
tip="$(git -C "$r" rev-parse HEAD)"
echo '{"id":"B-1","status":"Fixed"}' > "$tmp/rows/B-1.json"
echo churn > "$r/docs/design/shot.png" # untracked churn

rc=0
v() { # v <range> [args]
  local rg="$1"; shift
  bash "$root/tools/verify-batch.sh" docs/briefs/m1/b1 "$rg" --repo "$r" "$@" > "$out" 2>&1; rc=$?
}
expect() { # expect <case> <rc> <text>
  if [ "$rc" = "$2" ] && grep -qF -- "$3" "$out"; then echo "PASS $1"; else echo "FAIL $1 (rc $rc, want $2 and: $3)"; sed 's/^/    | /' "$out"; fails=$((fails + 1)); fi
}

v "$base..$tip" --tracker-dir "$tmp/rows" --claim B-1=Fixed
expect good 0 "RESULT: PASS"
expect good-tracker 0 "OK tracker: 1 rows match"
expect good-report 0 "OK report:"
expect good-status 0 "OK status: block names $work"
v "$base..$tip" --tracker-dir "$tmp/rows" --claim B-1=New
expect tracker-mismatch 1 "FAIL tracker: mismatch: B-1(row: Fixed, claimed: New)"
v "$base..$tip"
expect no-tracker-skip 0 "SKIP tracker"
echo y > "$r/real.txt"
v "$base..$tip" --no-tracker
expect dirty-tree 1 "FAIL tree: not churn: real.txt"
rm "$r/real.txt"
v "$base..$tip" --no-tracker
expect musts-skip 0 "SKIP musts"
printf -- '- **must** a.dart:1 bad -> fix it
2. must: b.dart:2 other
3. **must** c.dart:3 done (fixed in w2)
- **should** d
' > "$r/docs/briefs/m1/b1/REVIEW.md"
v "$base..$tip" --no-tracker
expect musts-open 1 "FAIL musts: 2 open must finding(s)"
expect musts-lines 1 "line(s): 1 2"
# (rc 1 below: the untracked REVIEW.md is a dirty tree; only the musts line matters)
printf -- '- **must** a.dart:1 bad (FIXED)
2. must: b.dart:2 other, answered by owner
- **must** c closed
' > "$r/docs/briefs/m1/b1/REVIEW.md"
v "$base..$tip" --no-tracker
expect musts-closed 1 "OK musts"
printf -- '- **must** a.dart:1 not fixed
- **must** b unfixed
- **must** c unanswered
- **must** d prefixed
- **must** e not yet fixed
- **must** f un-fixed
- **must** g isn'"'"'t fixed
- **must** h never closed
- **must** i has not been fixed
- **must** j wasn'"'"'t fixed
- **must** k won'"'"'t be fixed
- **must** l cannot be fixed
- **must** m can'"'"'t be closed
- **must** n isnt fixed
- **must** o wont be fixed
- **must** p hasn'"'"'t been fixed
- **must** q don'"'"'t fix: not closed
' > "$r/docs/briefs/m1/b1/REVIEW.md"
v "$base..$tip" --no-tracker
expect musts-negated 1 "FAIL musts: 17 open must finding(s) in docs/briefs/m1/b1/REVIEW.md at line(s): 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17"
printf -- '- **must** a.dart:1 Fixed in tl1 (x)
- **must** b (FIXED)
- **must** c fixed
- **must** d closed
- **must** e answered
' > "$r/docs/briefs/m1/b1/REVIEW.md"
v "$base..$tip" --no-tracker
expect musts-whole-words 1 "OK musts: no open must finding"
rm "$r/docs/briefs/m1/b1/REVIEW.md"
GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_EMAIL=t@t git -C "$r" commit -q --allow-empty -m foreign
bad="$(git -C "$r" rev-parse HEAD)"
v "$base..$bad" --no-tracker
expect identity 1 "FAIL commits: 3 commits, wrong identity on:"
expect status-tip-differs 1 "FAIL status: block for b1 does not name tip"
git -C "$r" reset -q --hard "$tip"
echo "2026-11-24 11:00:00 full check: FAILED (2 suites)" >> "$r/docs/briefs/m1/b1/run.log"
v "$base..$tip" --no-tracker
expect runlog-fail 1 "FAIL runlog: last full check line"
rm "$r/docs/briefs/m1/b1/run.log"
v "$base..$tip" --no-tracker
expect runlog-missing 1 "FAIL runlog: no 'full check:' line"
mv "$r/docs/briefs/m1/b1/REPORT.md" "$tmp/REPORT.md"
v "$base..$tip" --no-tracker
expect report-missing 1 "FAIL report: missing or empty"
bash "$root/tools/verify-batch.sh" > "$out" 2>&1; rc=$?
expect bad-use 2 "usage:"
# The refusals and handcommit checks (guards1 g2) read batch b2; only their own line is judged (b2 has no STATUS block).
b2=docs/briefs/m1/b2
mkdir -p "$r/$b2"
v2() { # v2 <range>
  bash "$root/tools/verify-batch.sh" "$b2" "$1" --repo "$r" --no-tracker > "$out" 2>&1; rc=$?
}
line() { # line <case> <text>: the output has this line
  if grep -qxF -- "$2" "$out"; then echo "PASS $1"; else echo "FAIL $1 (want: $2)"; sed 's/^/    | /' "$out"; fails=$((fails + 1)); fi
}
head='| job | kind | total | counted | stop |'
echo "2026-11-24 10:00:00 full check: All checks passed" > "$r/$b2/run.log"
v2 "$base..$tip"
line refusals-unguarded "SKIP refusals: no 'refusals guard: park' line in $b2/run.log"
line handcommit-unguarded "SKIP handcommit: no 'refusals guard: park' line in $b2/run.log"
echo "2026-11-24 10:00:01 refusals guard: park (guards1)" >> "$r/$b2/run.log"
v2 "$base..$tip"
line refusals-missing-file "FAIL refusals: missing $b2/REFUSALS.md"
printf 'j1 %s\nj2 %s proof\n' "$work" "$work" > "$r/$b2/done.txt"
printf '%s\n|---|---|---|---|---|\n| j1 | job | 0 | 0 | 0 |\n' "$head" > "$r/$b2/REFUSALS.md"
v2 "$base..$tip"
line refusals-no-row "FAIL refusals: no row for done job(s): j2"
printf '%s\n|---|---|---|---|---|\n| j1 | job | UNKNOWN | UNKNOWN | UNKNOWN |\n| j2 | job | 0 | 0 | 0 |\n' "$head" > "$r/$b2/REFUSALS.md"
v2 "$base..$tip"
line refusals-unknown-row "FAIL refusals: UNKNOWN row(s) for: j1"
printf '%s\n|---|---|---|---|---|\n| preflight | preflight | UNKNOWN | UNKNOWN | UNKNOWN |\n| j1 | job | 1 | 1 | 0 |\n| j2 | job | 0 | 0 | 0 |\n' "$head" > "$r/$b2/REFUSALS.md"
v2 "$base..$tip"
line refusals-ok "OK refusals: 3 row(s), none UNKNOWN (killed rows with an owner: line allowed), every STOP row has an owner: line"
printf '%s\n|---|---|---|---|---|\n| j1 | job | 1 | 0 | 1 |\n| j2 | job | 0 | 0 | 0 |\n' "$head" > "$r/$b2/REFUSALS.md"
v2 "$base..$tip"
line refusals-stop-no-owner "FAIL refusals: STOP row(s) with no owner: line in REVIEW.md or REPORT.md: j1"
echo "owner: j1 refused rm x, reviewed, fine" > "$r/$b2/REPORT.md"
v2 "$base..$tip"
line refusals-stop-owner "OK refusals: 2 row(s), none UNKNOWN (killed rows with an owner: line allowed), every STOP row has an owner: line"
line handcommit-no-code "OK handcommit: 0 commit(s); every code change is in done.txt or has an owner: line"
mkdir -p "$r/tools" "$r/packages/p/lib" "$r/packages/p/test"
echo 'echo hand' > "$r/tools/hand.sh"; git -C "$r" add tools/hand.sh; git -C "$r" commit -q -m "hand tool"
sh1="$(git -C "$r" rev-parse --short=8 HEAD)"
echo 'class A {}' > "$r/packages/p/lib/a.dart"; git -C "$r" add packages/p/lib/a.dart; git -C "$r" commit -q -m "hand lib"
sh2="$(git -C "$r" rev-parse --short=8 HEAD)"
echo 'void main() {}' > "$r/packages/p/test/a_test.dart"; git -C "$r" add packages/p/test/a_test.dart; git -C "$r" commit -q -m "hand test"
sh3="$(git -C "$r" rev-parse --short=8 HEAD)"
echo 'notes' > "$r/docs/n.md"; git -C "$r" add docs/n.md; git -C "$r" commit -q -m "docs only"
hand="$(git -C "$r" rev-parse HEAD)"
v2 "$tip..$hand"
line handcommit-hand "FAIL handcommit: commit(s) change code and are not in done.txt: $sh1 $sh2 $sh3"
printf 'j1 %s\n' "$(git -C "$r" rev-parse "$sh1")" >> "$r/$b2/done.txt"
echo "owner: $sh2 and $sh3 committed by hand, checked" >> "$r/$b2/REPORT.md"
v2 "$tip..$hand"
line handcommit-owner "OK handcommit: 3 commit(s); every code change is in done.txt or has an owner: line"
# The refusals rules of k5: a guard that did not run fails, only the last row of a job counts, a killed row needs an owner.
b3=docs/briefs/m1/b3
mkdir -p "$r/$b3"
v3() { # v3 <range>
  bash "$root/tools/verify-batch.sh" "$b3" "$1" --repo "$r" --no-tracker > "$out" 2>&1; rc=$?
}
once() { # once <case> <text>: the output has this line exactly once
  if [ "$(grep -cxF -- "$2" "$out")" = 1 ]; then echo "PASS $1"; else echo "FAIL $1 (want once: $2)"; sed 's/^/    | /' "$out"; fails=$((fails + 1)); fi
}
absent() { # absent <case> <text>: the output has no line starting with this text
  if grep -q -- "^$2" "$out"; then echo "FAIL $1 (want no line starting: $2)"; sed 's/^/    | /' "$out"; fails=$((fails + 1)); else echo "PASS $1"; fi
}
echo "2026-11-24 10:00:00 refusals guard: MISSING (run-refusals.sh did not run)" > "$r/$b3/run.log"
v3 "$base..$tip"
line refusals-guard-missing "FAIL refusals: run.log has refusals guard: MISSING"
echo "2026-11-24 10:00:01 refusals guard: park (guards1)" > "$r/$b3/run.log"
printf 'j1 %s\n' "$work" > "$r/$b3/done.txt"
printf '%s\n|---|---|---|---|---|\n| j1 | job | 1 | 0 | 1 |\n| j1 | job | 1 | 1 | 0 |\n' "$head" > "$r/$b3/REFUSALS.md"
v3 "$base..$tip"
absent refusals-superseded-no-fail "FAIL refusals"
once refusals-superseded "superseded STOP: j1"
line refusals-superseded-ok "OK refusals: 1 row(s), none UNKNOWN (killed rows with an owner: line allowed), every STOP row has an owner: line"
printf '%s\n|---|---|---|---|---|\n| j1 | job | 1 | 1 | 0 |\n| j1 | job | 1 | 0 | 1 |\n' "$head" > "$r/$b3/REFUSALS.md"
v3 "$base..$tip"
line refusals-clean-then-stop "FAIL refusals: STOP row(s) with no owner: line in REVIEW.md or REPORT.md: j1"
printf 'j1 %s\nj2 %s\n' "$work" "$work" > "$r/$b3/done.txt"
printf '%s\n|---|---|---|---|---|\n| j1 | killed | UNKNOWN | UNKNOWN | UNKNOWN |\n| j2 | job | 0 | 0 | 0 |\n' "$head" > "$r/$b3/REFUSALS.md"
v3 "$base..$tip"
line refusals-killed-no-owner "FAIL refusals: killed row(s) with no owner: line in REVIEW.md or REPORT.md: j1"
echo "owner: j1 killed at the deadline, stopped by hand, checked" > "$r/$b3/REPORT.md"
v3 "$base..$tip"
line refusals-killed-owner "OK refusals: 2 row(s), none UNKNOWN (killed rows with an owner: line allowed), every STOP row has an owner: line"
# A guard that did not run still lets the hand-commit check name a commit outside done.txt (fx2).
echo "2026-11-24 10:00:03 refusals guard: MISSING (run-refusals.sh did not run)" > "$r/$b3/run.log"
v3 "$tip..$hand"
line handcommit-missing-guard "FAIL handcommit: commit(s) change code and are not in done.txt: $sh1 $sh2 $sh3"
# Rows are read by cell count: a 5-cell row (job, kind, total, counted, stop) and a 6-cell row with a worker log cell
# after the kind (the log cell is never a count), so a 6-cell row with stop 0 is not a STOP and one with stop 2 still is.
b4=docs/briefs/m1/b4
mkdir -p "$r/$b4"
v4() { # v4 <range>
  bash "$root/tools/verify-batch.sh" "$b4" "$1" --repo "$r" --no-tracker > "$out" 2>&1; rc=$?
}
echo "2026-11-24 10:00:01 refusals guard: park (guards1)" > "$r/$b4/run.log"
printf 'k1 %s\n' "$work" > "$r/$b4/done.txt"
printf '%s\n|---|---|---|---|---|\n| k1 | job | 3 | 1 | 0 |\n' "$head" > "$r/$b4/REFUSALS.md"
v4 "$base..$tip"
line refusals-five-cell "OK refusals: 1 row(s), none UNKNOWN (killed rows with an owner: line allowed), every STOP row has an owner: line"
printf '%s\n%s\n%s\n' '| job | kind | worker log | total | counted | stop |' '|---|---|---|---|---|---|' '| k1 | job | worker log | 3 | 1 | 0 |' > "$r/$b4/REFUSALS.md"
v4 "$base..$tip"
line refusals-six-cell-not-stop "OK refusals: 1 row(s), none UNKNOWN (killed rows with an owner: line allowed), every STOP row has an owner: line"
printf '%s\n%s\n%s\n' '| job | kind | worker log | total | counted | stop |' '|---|---|---|---|---|---|' '| k1 | job | worker log | 3 | 1 | 2 |' > "$r/$b4/REFUSALS.md"
v4 "$base..$tip"
line refusals-six-cell-stop "FAIL refusals: STOP row(s) with no owner: line in REVIEW.md or REPORT.md: k1"
cases=41 # the number of case lines above
if [ "$fails" -gt 0 ]; then echo "RESULT: FAILED: $fails of $cases case(s) failed"; exit 1; fi
echo "RESULT: ok: $cases case(s) passed"
