#!/usr/bin/env bash
# Tests tools/selftest.sh's SELFTEST_SUITE (runner | rest) and SELFTEST_SKIP filters.
#
#   bash tools/tests/selftest-suite-test.sh
#
# SELFTEST_SUITE=runner runs only the scripts named in <dir>/runner-suite.txt, =rest runs the others,
# unset runs all. SELFTEST_SKIP is a comma list of script names to leave out. SELFTEST_ONLY, SELFTEST_SKIP and
# SELFTEST_SUITE all apply together. An unknown suite value, or a list entry with no script, is bad input (exit 3).
# The fixture folder holds five tiny passing scripts and a list naming two of them. One last case checks the real
# tools/tests/runner-suite.txt: sorted, no duplicates, every name is a real script.
# SELFTEST_LOCK points inside the temp folder, so the cases work while another selftest.sh holds its own lock.
# Prints PASS <case> / FAIL <case> and exits 1 if any case failed.
set -u

cd "$(dirname "$0")/../.." || exit 2
root="$(pwd)"
selftest="$root/tools/selftest.sh"
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/selftest-suite-XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT

fails=0
cases=0
pass() { echo "PASS $1"; }
fail() { echo "FAIL $1"; fails=$((fails + 1)); }

out="$tmp/out.txt"
report() { # <case> <0 passed | 1 failed>
  cases=$((cases + 1))
  if [ "$2" = 0 ]; then
    pass "$1"
  else
    fail "$1"
    sed 's/^/    | /' "$out"
  fi
}
last() { tail -n 1 "$out"; }
ran() { grep -c '^PASS  ' "$out"; }
has() { grep -qE "^PASS  .*/$1 " "$out"; }
run() { # <dir>: runs selftest.sh on <dir>; the filters come from the caller's environment
  rc=0
  SELFTEST_LOCK="$tmp/lock" bash "$selftest" "$1" > "$out" 2>&1 || rc=$?
}

fix="$tmp/fix"
mkdir -p "$fix"
for n in a b c d e; do
  printf '#!/usr/bin/env bash\necho "PASS fixture %s"\n' "$n" > "$fix/$n-test.sh"
done
printf 'b-test.sh\nd-test.sh\n' > "$fix/runner-suite.txt"

run "$fix"
if [ "$rc" = 0 ] && [ "$(ran)" = 5 ] && last | grep -qF 'RESULT: ok: 5 script(s)'; then r=0; else r=1; fi
report "unset runs all five scripts" "$r"

SELFTEST_SUITE=runner run "$fix"
if [ "$rc" = 0 ] && [ "$(ran)" = 2 ] && has b-test.sh && has d-test.sh; then r=0; else r=1; fi
report "SELFTEST_SUITE=runner runs only the two listed scripts" "$r"

SELFTEST_SUITE=rest run "$fix"
if [ "$rc" = 0 ] && [ "$(ran)" = 3 ] && has a-test.sh && has c-test.sh && has e-test.sh &&
  ! has b-test.sh && ! has d-test.sh; then r=0; else r=1; fi
report "SELFTEST_SUITE=rest runs only the three others" "$r"

SELFTEST_SUITE=runner run "$fix"
n_runner="$(ran)"
cp "$out" "$tmp/runner-out.txt"
SELFTEST_SUITE=rest run "$fix"
n_rest="$(ran)"
overlap="$(grep '^PASS  ' "$out" | grep -cE '/(b|d)-test\.sh ')"
if [ $((n_runner + n_rest)) = 5 ] && [ "$overlap" = 0 ]; then r=0; else r=1; fi
report "runner and rest are disjoint and add up to all ($n_runner + $n_rest)" "$r"

SELFTEST_SKIP="a-test.sh,e-test.sh" run "$fix"
if [ "$rc" = 0 ] && [ "$(ran)" = 3 ] && ! has a-test.sh && ! has e-test.sh && has c-test.sh; then r=0; else r=1; fi
report "SELFTEST_SKIP leaves out the named scripts" "$r"

SELFTEST_SUITE=rest SELFTEST_SKIP="a-test.sh" run "$fix"
if [ "$rc" = 0 ] && [ "$(ran)" = 2 ] && has c-test.sh && has e-test.sh; then r=0; else r=1; fi
report "SELFTEST_SUITE and SELFTEST_SKIP both apply" "$r"

SELFTEST_SUITE=runner SELFTEST_ONLY="b-test.sh,c-test.sh" run "$fix"
if [ "$rc" = 0 ] && [ "$(ran)" = 1 ] && has b-test.sh; then r=0; else r=1; fi
report "SELFTEST_SUITE and SELFTEST_ONLY intersect" "$r"

SELFTEST_SUITE=bogus run "$fix"
if [ "$rc" = 3 ] && last | grep -qF 'RESULT: BAD INPUT:'; then r=0; else r=1; fi
report "an unknown SELFTEST_SUITE value is bad input (exit 3)" "$r"

stale="$tmp/stale"
mkdir -p "$stale"
cp "$fix/a-test.sh" "$fix/b-test.sh" "$stale/"
printf 'b-test.sh\nmissing-test.sh\n' > "$stale/runner-suite.txt"
SELFTEST_SUITE=rest run "$stale"
if [ "$rc" = 3 ] && last | grep -qF 'RESULT: BAD INPUT:' && grep -qF 'missing-test.sh' "$out"; then r=0; else r=1; fi
report "a list entry with no script is bad input (exit 3)" "$r"

nolist="$tmp/nolist"
mkdir -p "$nolist"
cp "$fix/a-test.sh" "$fix/b-test.sh" "$nolist/"
SELFTEST_SUITE=runner run "$nolist"
runner_rc=$rc
SELFTEST_SUITE=rest run "$nolist"
if [ "$runner_rc" = 3 ] && [ "$rc" = 0 ] && [ "$(ran)" = 2 ]; then r=0; else r=1; fi
report "no list file: runner is bad input, rest runs all" "$r"

crlf="$tmp/crlf"
mkdir -p "$crlf"
cp "$fix"/*-test.sh "$crlf/"
printf 'b-test.sh\r\nd-test.sh\r\n' > "$crlf/runner-suite.txt"
SELFTEST_SUITE=runner run "$crlf"
if [ "$rc" = 0 ] && [ "$(ran)" = 2 ] && has b-test.sh && has d-test.sh; then r=0; else r=1; fi
report "a list with CRLF line endings works" "$r"

# The filters are selftest.sh's own: the scripts it starts must not inherit them, or a nested selftest.sh
# call inside a test would apply the outer run's filter (seen in the combined check).
envdir="$tmp/envdir"
mkdir -p "$envdir"
cat > "$envdir/env-test.sh" <<'FIXTURE'
#!/usr/bin/env bash
echo "suite=${SELFTEST_SUITE+set} skip=${SELFTEST_SKIP+set} only=${SELFTEST_ONLY+set}" > "$ENV_SEEN"
echo "PASS the fixture ran"
FIXTURE
ENV_SEEN="$tmp/env-seen.txt" SELFTEST_SUITE=rest SELFTEST_SKIP=zz-test.sh SELFTEST_ONLY=env-test.sh run "$envdir"
if [ "$rc" = 0 ] && [ "$(ran)" = 1 ] && [ "$(cat "$tmp/env-seen.txt" 2> /dev/null)" = "suite= skip= only=" ]; then r=0; else r=1; fi
report "the scripts selftest.sh starts do not inherit SELFTEST_SUITE, SELFTEST_SKIP or SELFTEST_ONLY" "$r"

# SELFTEST_LOCK_WAIT is read by selftest.sh and must not reach the scripts it starts either, or a nested run waits.
waitdir="$tmp/waitdir"
mkdir -p "$waitdir"
cat > "$waitdir/wait-test.sh" <<'FIXTURE'
#!/usr/bin/env bash
if [ "${SELFTEST_LOCK_WAIT+x}" ]; then state=set; else state=unset; fi
echo "$state" > "$WAIT_SEEN"
echo "PASS the fixture ran"
FIXTURE
WAIT_SEEN="$tmp/wait-seen.txt" SELFTEST_LOCK_WAIT=5 run "$waitdir"
if [ "$rc" = 0 ] && [ "$(ran)" = 1 ] && [ "$(cat "$tmp/wait-seen.txt" 2> /dev/null)" = unset ]; then r=0; else r=1; fi
report "the scripts selftest.sh starts do not inherit SELFTEST_LOCK_WAIT" "$r"

# The real list: sorted, no duplicates, every name is a script in tools/tests.
list="$root/tools/tests/runner-suite.txt"
problems=""
[ -f "$list" ] || problems="missing list"
if [ -z "$problems" ]; then
  tr -d '\r' < "$list" > "$tmp/real.txt"
  LC_ALL=C sort -c "$tmp/real.txt" 2> /dev/null || problems="not sorted"
  [ -z "$(LC_ALL=C sort "$tmp/real.txt" | uniq -d)" ] || problems="$problems duplicates"
  while IFS= read -r name; do
    [ -f "$root/tools/tests/$name" ] || problems="$problems missing:$name"
  done < "$tmp/real.txt"
fi
echo "$problems" > "$out"
if [ -z "$problems" ]; then r=0; else r=1; fi
report "the real runner-suite.txt is sorted, unique, and names real scripts" "$r"

if [ "$fails" -gt 0 ]; then
  echo "RESULT: FAILED: $fails of $cases case(s) failed"
  exit 1
fi
echo "RESULT: ok: $cases case(s) passed"
exit 0
