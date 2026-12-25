#!/usr/bin/env bash
# Tests the passes tools/selftest.sh remembers per script (tools/selftest-remember.sh): with SELFTEST_PASSES set, a
# script that passed is not run again until a file of its own key changes: tools/, the four check files and the paths
# of its row in tools/tests/outside-reads.txt (the whole repo for a * row or no row). Without it every script runs.
#
#   bash tools/tests/selftest-remember-test.sh
#
# The copy is a temp git repo with the check scripts, selftest.sh and four stub scripts: a (row docs/a.md), b (row
# docs/b.md), s (a * row), n (no row). Each stub appends its letter to RAN_LOG; files in CTL steer it (<name>.fail,
# <name>.sleep, <name>.touch = a repo file it appends to). Prints PASS <case> / FAIL <case>; exits 1 on a failure.
set -u

cd "$(dirname "$0")/../.." || exit 2
src="$(pwd)"
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/selftest-remember-XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT
export TMPDIR="$tmp/tmp"
export CTL="$tmp/ctl" RAN_LOG="$tmp/ran.txt"
mkdir -p "$TMPDIR" "$CTL" || exit 2

fails=0
cases=0
out="$tmp/out.txt"
repo="$tmp/repo"
passes="$repo/.dart_tool/selftest-passes.tsv"

report() { # report <case> <0 passed | 1 failed>
  cases=$((cases + 1))
  if [ "$2" = 0 ]; then
    echo "PASS $1"
  else
    echo "FAIL $1"
    fails=$((fails + 1))
    echo "    | ran: $(ran)  exit: $rc"
    sed 's/^/    | /' "$out"
  fi
}

mkdir -p "$repo/tools/tests" "$repo/docs"
for script in check.sh check-par.sh check-cache.sh check-memory.sh affected.sh affected-reads.sh selftest.sh selftest-remember.sh; do
  [ -f "$src/tools/$script" ] && cp "$src/tools/$script" "$repo/tools/$script"
done
for name in a b s n; do
  cat > "$repo/tools/tests/$name-test.sh" << 'EOF'
#!/usr/bin/env bash
me="${0##*/}"
me="${me%-test.sh}"
echo "$me" >> "${RAN_LOG:?}"
[ ! -f "$CTL/$me.sleep" ] || sleep 30
[ ! -f "$CTL/$me.touch" ] || echo "by $me $RANDOM$RANDOM" >> "$(cat "$CTL/$me.touch")"
[ ! -f "$CTL/$me.fail" ]
EOF
done
printf 'a-test.sh | docs/a.md | a\nb-test.sh | docs/b.md | b\ns-test.sh | * docs/a.md | s\n' \
  > "$repo/tools/tests/outside-reads.txt"
for f in docs/a.md docs/b.md docs/other.md tools/note.txt; do echo "$f" > "$repo/$f"; done
echo "packages: {}" > "$repo/pubspec.lock"
echo ".dart_tool/" > "$repo/.gitignore"
git init -q "$repo"
git -C "$repo" add .gitignore docs pubspec.lock tools 2> /dev/null

unset SELFTEST_PASSES SELFTEST_JOBS SELFTEST_TIMEOUT SELFTEST_TIMEOUTS SELFTEST_ONLY SELFTEST_SKIP SELFTEST_SUITE \
  CHECK_JOBS CHECK_FAIL_FAST CHECK_SKIP CHECK_CACHE
export SELFTEST_LOCK="$tmp/selftest.lock" CHECK_DART=true CHECK_FLUTTER=true

rc=0
run() { # run [NAME=value ...] -- [selftest args]: a remembering run of the copy
  local -a vars=()
  while [ $# -gt 0 ] && [ "$1" != -- ]; do vars+=("$1") && shift; done
  [ $# -gt 0 ] && shift
  : > "$RAN_LOG"
  rc=0
  (cd "$repo" && env SELFTEST_PASSES="$passes" ${vars[@]+"${vars[@]}"} bash tools/selftest.sh "$@") > "$out" 2>&1 || rc=$?
}
ran() { sort "$RAN_LOG" | tr -d '\n'; }                                  # the stubs that ran, e.g. "abns"
said() { grep -qE "$1" "$out"; }                                         # said <extended regex>
counted() { said "^RESULT: ok: 4 script\(s\) passed \([0-9]+s, $1 remembered\)"; } # counted <remembered>
change() { echo "change $RANDOM$RANDOM" >> "$repo/$1"; }
check() { # check <case> <expression...>: reports the case from the expression's status
  local name="$1" r=1
  shift
  "$@" && r=0
  report "$name" "$r"
}

touch "$CTL/a.fail" "$CTL/b.sleep"
run SELFTEST_TIMEOUTS=b-test.sh=2 -- -j 4
first() { [ "$(ran)" = abns ] && [ "$rc" = 2 ] && said '^TIMEOUT tools/tests/b-test.sh' && said '^FAIL  tools/tests/a-test.sh'; }
check "a first run runs every script" first

rm -f "$CTL/a.fail" "$CTL/b.sleep"
run
again() { [ "$(ran)" = ab ] && [ "$rc" = 0 ] && counted 2; }
check "a failed and a timed-out script run again, the passed ones do not" again

run -- -j 4
none() { [ "$(ran)" = "" ] && [ "$rc" = 0 ] && counted 4 && said '^PASS  tools/tests/a-test.sh \(passed [0-9]+[smhd] ago\)$'; }
check "on the same tree nothing runs and every script is counted" none

change docs/a.md
run
row() { [ "$(ran)" = ans ] && counted 1 && said '^PASS  tools/tests/b-test.sh \(passed '; }
check "a change to a file of a's row reruns a, the * script and the rowless one, not b" row

change docs/other.md
run -- -j 4
other() { [ "$(ran)" = ns ] && counted 2; }
check "a change to any other file reruns only the * script and the rowless one" other

change tools/note.txt
run
check "a change under tools/ reruns every script" eval '[ "$(ran)" = abns ]'

change docs/b.md
echo docs/b.md > "$CTL/b.touch"
run -- -j 4
rm -f "$CTL/b.touch"
run
check "a script that changes a file of its row while it runs is not remembered" eval '[[ "$(ran)" == *b* ]]'
run
check "and it is remembered after a run that changes nothing" eval '[ "$(ran)" = "" ]'

git -C "$repo" update-index --assume-unchanged docs/a.md
change docs/a.md
run
check "a file git is told not to look at is never trusted: its scripts run" eval '[[ "$(ran)" == a* ]]'
git -C "$repo" update-index --no-assume-unchanged docs/a.md

run # a is remembered again
git -C "$repo" rm -qf --cached docs/a.md
run
check "a file of its row that git no longer tracks reruns the script" eval '[[ "$(ran)" == a* ]]'
git -C "$repo" add docs/a.md

: > "$RAN_LOG"
(cd "$repo" && bash tools/selftest.sh -j 4) > "$out" 2>&1 || rc=$?
check "without SELFTEST_PASSES every script runs" eval '[ "$(ran)" = abns ]'

check_run() { # check_run <check.sh args>
  : > "$RAN_LOG"
  rc=0
  (cd "$repo" && bash tools/check.sh "$@") > "$out" 2>&1 || rc=$?
}
memory="$repo/.git/check-memory.tsv" # check.sh remembers here, in the copy's temp repo
rm -f "$memory"
check_run tools
change docs/other.md
check_run tools
through() { [ "$(ran)" = ns ] && [ "$rc" = 0 ]; }
check "through check.sh a second run reruns only what the change reaches" through
export SELFTEST_PASSES="$passes" # even one left in the caller's environment
check_run --no-cache tools
unset SELFTEST_PASSES
check "through check.sh --no-cache runs every script" eval '[ "$(ran)" = abns ]'

# A ! row: the script reads git state, which no content key holds, so it is never remembered, nor is the suite.
cp "$repo/tools/tests/n-test.sh" "$repo/tools/tests/w-test.sh"
echo 'w-test.sh | ! | reads git state' >> "$repo/tools/tests/outside-reads.txt"
run
run
check "a script with a ! row is never remembered" eval '[ "$(ran)" = w ]'
rm -f "$memory"
check_run tools
check_run tools
check "through check.sh it runs again on the same tree" eval '[ "$(ran)" = w ] && [ "$rc" = 0 ]'

if [ "$fails" -gt 0 ]; then
  echo "RESULT: $fails of $cases case(s) failed"
  exit 1
fi
echo "RESULT: ok: $cases case(s) passed"
exit 0
