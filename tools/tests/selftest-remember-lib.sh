# The shared setup of selftest-remember-test.sh and selftest-remember-inside-test.sh: sourced, never run on its own. It
# is not named *-test.sh, so tools/selftest.sh does not run it.
#
# The copy is a temp git repo with the check scripts, selftest.sh and four stub scripts: a (row docs/a.md), b (row
# docs/b.md), s (a * row), n (no row). Each stub appends its letter to RAN_LOG; files in CTL steer it (<name>.fail,
# <name>.sleep, <name>.touch = a repo file it appends to).
# A caller gets: run, ran, said, counted, change, check, finish, and the variables repo, out, passes, rc.
set -u

cd "$(dirname "${BASH_SOURCE[0]}")/../.." || exit 2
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
change() { echo "# change $RANDOM$RANDOM" >> "$repo/$1"; }
check() { # check <case> <expression...>: reports the case from the expression's status
  local name="$1" r=1
  shift
  "$@" && r=0
  report "$name" "$r"
}

# finish: the RESULT line and the exit code, as the last line of a test file.
finish() {
  if [ "$fails" -gt 0 ]; then
    echo "RESULT: $fails of $cases case(s) failed"
    exit 1
  fi
  echo "RESULT: ok: $cases case(s) passed"
  exit 0
}
