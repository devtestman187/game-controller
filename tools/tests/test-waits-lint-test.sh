#!/usr/bin/env bash
# Tests tools/test-waits-lint.sh, the real-time waits lint of tools/check.sh: it counts real-time markers per
# test file and compares the counts with a per-file baseline (path<TAB>marker<TAB>count).
#
#   bash tools/tests/test-waits-lint-test.sh
#
# Each case builds a small fixture tree in a temp dir and runs the lint with WAITS_LINT_ROOT pointing at it.
# The fixture baseline sits at <root>/tools/test-waits-baseline.txt, where the lint looks by default.
# Cases: (1) a new marker fails and names file, marker and counts; (2) a count equal to the baseline passes;
# (3) a count above the baseline fails; (4) a count below passes with a note to lower the baseline;
# (5) markers outside the scanned roots are ignored; (6) a path with a space works; (7) the extra markers
# count only in plain dart-test packages; (8) --write-baseline writes lines the lint then accepts.
# Prints PASS <case> / FAIL <case>; the last line is the RESULT line.
set -u

cd "$(dirname "$0")/../.." || exit 2
src="$(pwd)"
lint="$src/tools/test-waits-lint.sh"
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/waits-lint-XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT

fails=0
cases=0
out="$tmp/out.txt"
tab=$'\t'
msg="wait on a condition (until / a receipt) with a bounded budget; if a real-time wait is truly needed, raise the baseline in the same commit with a one-line reason in the commit body."

report() { # report <case> <0 passed | 1 failed>
  cases=$((cases + 1))
  if [ "$2" = 0 ]; then
    echo "PASS $1"
  else
    echo "FAIL $1"
    fails=$((fails + 1))
    sed 's/^/    | /' "$out"
  fi
}

newroot() { # newroot <name>: an empty fixture repo root, path printed
  mkdir -p "$tmp/$1/tools"
  : > "$tmp/$1/tools/test-waits-baseline.txt"
  echo "$tmp/$1"
}

run() { # run <root>: runs the lint, output to $out, status in $rc
  WAITS_LINT_ROOT="$1" bash "$lint" > "$out" 2>&1
  rc=$?
}

has() { grep -qF -- "$1" "$out"; }

# 1. A new marker in a file the baseline does not know fails and names file, marker and counts.
r="$(newroot c1)"
mkdir -p "$r/packages/party_host/test"
printf 'void main() {\n  runAsync(() async {});\n  runAsync(() async {});\n}\n' > "$r/packages/party_host/test/a_test.dart"
run "$r"
ok=1
[ "$rc" -ne 0 ] && has "packages/party_host/test/a_test.dart" && has "runAsync(" && has "baseline 0" && has "found 2" && has "$msg" && ok=0
tail -n 1 "$out" | grep -qF "waits lint: FAILED" || ok=1
report "new marker fails and names file, marker, counts" "$ok"

# 2. A file at its baseline count passes.
r="$(newroot c2)"
mkdir -p "$r/controller_app/test"
printf 'void main() { Stopwatch(); DateTime.now(); }\n' > "$r/controller_app/test/b_test.dart"
printf 'controller_app/test/b_test.dart%sStopwatch(%s1\ncontroller_app/test/b_test.dart%sDateTime.now(%s1\n' "$tab" "$tab" "$tab" "$tab" > "$r/tools/test-waits-baseline.txt"
run "$r"
ok=1
[ "$rc" -eq 0 ] && [ "$(tail -n 1 "$out")" = "waits lint: ok" ] && ok=0
report "count at baseline passes" "$ok"

# 3. A count above the baseline fails.
r="$(newroot c3)"
mkdir -p "$r/tv_test_app/test"
printf 'void main() { sleep(a); sleep(b); sleep(c); }\n' > "$r/tv_test_app/test/c_test.dart"
printf 'tv_test_app/test/c_test.dart%ssleep(%s2\n' "$tab" "$tab" > "$r/tools/test-waits-baseline.txt"
run "$r"
ok=1
[ "$rc" -ne 0 ] && has "tv_test_app/test/c_test.dart" && has "sleep(" && has "baseline 2" && has "found 3" && has "$msg" && ok=0
report "count above baseline fails" "$ok"

# 4. A count below the baseline passes with a note to lower the baseline.
r="$(newroot c4)"
mkdir -p "$r/packages/ui/test"
printf 'void main() { Stopwatch(); }\n' > "$r/packages/ui/test/d_test.dart"
printf 'packages/ui/test/d_test.dart%sStopwatch(%s3\n' "$tab" "$tab" > "$r/tools/test-waits-baseline.txt"
run "$r"
ok=1
[ "$rc" -eq 0 ] && has "lower the baseline" && has "packages/ui/test/d_test.dart" && [ "$(tail -n 1 "$out")" = "waits lint: ok" ] && ok=0
report "count below baseline passes with a note" "$ok"

# 5. Markers outside the scanned roots are ignored.
r="$(newroot c5)"
mkdir -p "$r/packages/ui/lib/src" "$r/packages/ui/lib/src/testing" "$r/tv_test_app/integration_test" "$r/tools/sim"
printf 'void f() { sleep(1); runAsync(); }\n' > "$r/packages/ui/lib/src/real.dart"
printf 'void main() { sleep(1); runAsync(); }\n' > "$r/tv_test_app/integration_test/e_test.dart"
printf 'void main() { sleep(1); }\n' > "$r/tools/sim/f_test.dart"
printf 'void f() { }\n' > "$r/packages/ui/lib/src/testing/clean.dart"
run "$r"
ok=1
[ "$rc" -eq 0 ] && [ "$(tail -n 1 "$out")" = "waits lint: ok" ] && ! has "real.dart" && ok=0
report "markers outside the scanned roots are ignored" "$ok"

# 5b. lib/src/testing IS scanned.
r="$(newroot c5b)"
mkdir -p "$r/packages/ui/lib/src/testing"
printf 'void f() { Stopwatch(); }\n' > "$r/packages/ui/lib/src/testing/fake.dart"
run "$r"
ok=1
[ "$rc" -ne 0 ] && has "packages/ui/lib/src/testing/fake.dart" && ok=0
report "lib/src/testing is scanned" "$ok"

# 6. A path with a space works.
r="$(newroot c6)"
mkdir -p "$r/packages/ui/test/sub dir"
printf 'void main() { runAsync(() {}); }\n' > "$r/packages/ui/test/sub dir/g test.dart"
run "$r"
ok=1
[ "$rc" -ne 0 ] && has "packages/ui/test/sub dir/g test.dart" && ok=0
printf 'packages/ui/test/sub dir/g test.dart%srunAsync(%s1\n' "$tab" "$tab" > "$r/tools/test-waits-baseline.txt"
run "$r"
[ "$rc" -eq 0 ] || ok=1
report "path with a space works" "$ok"

# 7. The extra markers count only in protocol, connection and metrics.
r="$(newroot c7)"
mkdir -p "$r/packages/ui/test" "$r/packages/protocol/test"
printf 'void main() { Future.delayed(d); Future<void>.delayed(d); x.timeout(d); Timer(d, f); }\n' > "$r/packages/ui/test/h_test.dart"
run "$r"
ok=1
[ "$rc" -eq 0 ] && ok=0
cp "$r/packages/ui/test/h_test.dart" "$r/packages/protocol/test/h_test.dart"
run "$r"
if [ "$rc" -ne 0 ] && has "Future.delayed(" && has "Future<void>.delayed(" && has ".timeout(" && has "Timer(" && ! has "packages/ui/test/h_test.dart"; then :; else ok=1; fi
report "extra markers count only in plain dart-test packages" "$ok"

# 8. --write-baseline writes path<TAB>marker<TAB>count lines, sorted, and the lint accepts them.
r="$(newroot c8)"
mkdir -p "$r/packages/metrics/test"
printf 'void main() { Timer(a, b); Timer(a, b); sleep(1); }\n' > "$r/packages/metrics/test/i_test.dart"
WAITS_LINT_ROOT="$r" bash "$lint" --write-baseline > "$out" 2>&1
wrc=$?
want="packages/metrics/test/i_test.dart${tab}Timer(${tab}2
packages/metrics/test/i_test.dart${tab}sleep(${tab}1"
got="$(tr -d '\r' < "$r/tools/test-waits-baseline.txt")"
ok=1
[ "$wrc" -eq 0 ] && [ "$got" = "$want" ] && ok=0
run "$r"
[ "$rc" -eq 0 ] || ok=1
report "--write-baseline writes lines the lint accepts" "$ok"

cd "$src" || exit 2
if [ "$fails" -gt 0 ]; then
  echo "RESULT: FAILED: $fails of $cases case(s) failed"
  exit 1
fi
echo "RESULT: ok: $cases case(s) passed"
exit 0
