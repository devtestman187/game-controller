#!/usr/bin/env bash
# Tests tools/brief-check-workers.sh through tools/brief-check.sh: a numbered do: line that asks a
# worker for something it may not run (git writes, export or VAR=value, a redirect to a file,
# rm/mv/cp/tee, sed -i, patch, print, kill, a .patch file, a path outside the worktree unless the
# brief's read: line holds its folder) FAILs as `FAIL worker <job>`. A negated line or a term
# quoted in backticks passes. The last part prints the rule's hits over the other real briefs
# (HIT <file>:<line>): a false-hit corpus that does not fail the test.
#   bash tools/tests/brief-check-workers-test.sh
set -u
cd "$(dirname "$0")/../.." || exit 2
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/brief-check-workers-test-XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT
fails=0
out="$tmp/out.txt"
batch="$tmp/batch"
run_batch() { # run_batch <job>: brief-check the batch in $batch, the result in rc and $out
  rc=0
  BRIEF_CHECK_ROOT="$tmp" BRIEF_CHECK_REF= bash tools/brief-check.sh "$batch" > "$out" 2>&1 || rc=$?
}
case_() { # case_ <name> <rc wanted> <text wanted or ""> <brief lines...>
  local name=$1 want=$2 text=$3 rc
  shift 3
  rm -rf "$batch"; mkdir -p "$batch"; echo j > "$batch/waves.txt"
  printf '%s\n' "job: j" "allow: a/b.dart" "$@" > "$batch/j.md"
  run_batch j
  if [ "$rc" = "$want" ] && { [ -z "$text" ] || grep -qF -- "$text" "$out"; }; then echo "PASS $name"; else echo "FAIL $name (rc $rc)"; sed 's/^/    | /' "$out"; fails=$((fails + 1)); fi
}
real_() { # real_ <job> <brief>: a real brief, copied as job <job>, must FAIL worker on its own rule
  rc=0
  rm -rf "$batch"; mkdir -p "$batch"; echo "$1" > "$batch/waves.txt"; cp "$2" "$batch/$1.md"
  run_batch "$1"
  if [ "$rc" = 1 ] && grep -qF "FAIL worker $1:" "$out"; then echo "PASS real $1"; else echo "FAIL real $1 (rc $rc)"; sed 's/^/    | /' "$out"; fails=$((fails + 1)); fi
}
case_ git-apply 1 'FAIL worker j' '1 Run git apply the draft'
case_ git-add 1 'FAIL worker j' '1 Run git add the file'
case_ git-commit 1 'FAIL worker j' '1 Run git commit the change'
case_ git-checkout 1 'FAIL worker j' '1 Run git checkout the branch'
case_ git-restore 1 'FAIL worker j' '1 Run git restore the file'
case_ git-reset 1 'FAIL worker j' '1 Run git reset the file'
case_ git-stash 1 'FAIL worker j' '1 Run git stash the work'
case_ inline-var 1 'FAIL worker j' '1 Run FOO=1 flutter test'
case_ export 1 'FAIL worker j' '1 export K1_DIR'
case_ set-variable 1 'FAIL worker j' '1 set the variable K1_DIR'
case_ env-var 1 'FAIL worker j' '1 write PNGs into env K1_RENDER_DIR'
case_ rm 1 'FAIL worker j' '1 rm the temp file'
case_ mv 1 'FAIL worker j' '1 mv the draft aside'
case_ cp 1 'FAIL worker j' '1 cp the draft aside'
case_ tee 1 'FAIL worker j' '1 tee the output to the log'
case_ redirect 1 'FAIL worker j' '1 Run flutter test > out.txt'
case_ sed-i 1 'FAIL worker j' '1 run sed -i on the file'
case_ patch-p1 1 'FAIL worker j' '1 patch -p1 the draft'
case_ print-call 1 'FAIL worker j' '1 add print(x) to the test'
case_ print-the 1 'FAIL worker j' '1 print the number of rows'
case_ debug-print 1 'FAIL worker j' '1 debugPrint the value'
case_ abs-path 1 'FAIL worker j' '1 look at E:/AI/other/shot.png'
case_ abs-path-granted 0 '' 'read: E:/AI/other' '1 look at E:/AI/other/shot.png'
case_ patch-file 1 'FAIL worker j' '1 apply the draft k1.patch'
case_ kill 1 'FAIL worker j' '1 kill the process'
case_ negated-never 0 '' '1 Never run git apply'
case_ negated-do-not 0 '' '1 Do not print anything'
case_ negated-no-print 0 '' '1 No print in tests'
case_ quoted-in-backticks 0 '' '1 Quote the line `git apply` in the report'
case_ plain-add-field 0 '' '1 Add a field'
case_ standing-sentence 0 '' '1 Change files only with Edit. Never use output redirects, VAR=value prefixes, rm, mv, cp, tee, sed -i or git writes'
case_ dots-ellipsis 0 '' '1 Add the field ...'
case_ parent-path 1 'FAIL worker j' '1 look at ../x/shot.png'
case_ non-ascii-no-read 1 'FAIL worker j' '1 — look at D:/AI/other/x.png'
case_ non-ascii-read 0 '' 'read: D:/AI/other' '1 — look at D:/AI/other/x.png'
case_ sentence-break 1 'FAIL worker j' "1 Don't stop. Run git commit the change"
case_ worker-dart-run 1 'FAIL worker-cmd j' '1 Run dart run tools/sim/x.dart'
case_ worker-dart-format 1 'FAIL worker-cmd j' '1 Run dart format lib'
case_ worker-sim-test 0 '' '1 Run bash tools/tests/sim-test.sh'
case_ worker-fmt-sh 0 '' '1 Run bash tools/fmt.sh tools/sim'
case_ worker-dart-run-negated 0 '' '1 Never dart run anything'
case_ worker-dart-run-quoted 0 '' '1 Run the check `dart run tools/sim/x.dart` in the report'
real_ k1 docs/briefs/m17/remoteshop1a2/k1.md
real_ k2 docs/briefs/m17/remoteshop1a2/k2.md
real_ k6 docs/briefs/m17/remoteshop1a2/k6.md
# The false-hit corpus: every brief of the four batches (not the -report or -review files, nor k1 k2 k6,
# which must fail above) runs through the rule, with fail stubbed to print the hit.
(
  fail() { n=$(printf '%s' "$*" | sed -n 's/.*do: line \([0-9]*\) .*/\1/p'); echo "HIT $CUR:$n $*"; }
  field() { sed -n "s/^$2: *//p" "$1" | head -n 1 | tr -d '\r'; }
  . tools/brief-check-workers.sh || exit 1
  for f in docs/briefs/m17/remoteshop1a2/*.md docs/briefs/m17/remoteshop1a/*.md \
    docs/briefs/m17/cityS1/*.md docs/briefs/m17/hud4c/*.md; do
    case $f in *-report.md | *-review.md | */k1.md | */k2.md | */k6.md) continue ;; esac
    CUR=$f
    workers_check "$(basename "$f" .md)" "$f"
  done
  echo "corpus: done"
) || fails=$((fails + 1))
[ "$fails" = 0 ] || exit 1
