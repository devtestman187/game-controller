#!/usr/bin/env bash
# Tests that tools/check.sh never caches the tools suite (tools/check-cache.sh): its tests read repo files
# outside tools/ (docs, workflow files, every pubspec.yaml, the whole tree for tv-word), so no key over a list of
# paths can be complete. Like format and analyze, it runs on every check, even with the inputs unchanged.
# A control package suite (protocol) is still cached, so the case shows the rule is the tools suite's alone.
#
#   bash tools/tests/check-cache-tools-test.sh
#
# The copy is a temp git repo: check.sh, check-par.sh, check-cache.sh and affected.sh under tools/, a stub
# tools/selftest.sh (the tools suite's command) and a protocol package. The dart stub (CHECK_DART) and the
# selftest stub log one line each to STUB_LOG. Prints PASS <case> / FAIL <case>; exits 1 if any case failed.
set -u

cd "$(dirname "$0")/../.." || exit 2
src="$(pwd)"
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/check-cache-tools-XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT
export TMPDIR="$tmp/tmp" # check.sh keeps its per-check logs here, removed with $tmp
mkdir -p "$TMPDIR" || exit 2

fails=0
cases=0
out="$tmp/out.txt"
repo="$tmp/repo"
cache="$repo/.dart_tool/check-cache.tsv"

# report <case> <0 passed | 1 failed>: on a failure, show what check.sh printed.
report() {
  cases=$((cases + 1))
  if [ "$2" = 0 ]; then
    echo "PASS $1"
  else
    echo "FAIL $1"
    fails=$((fails + 1))
    sed 's/^/    | /' "$out"
  fi
}

mkdir -p "$repo/tools" "$repo/packages/protocol/lib" "$repo/packages/protocol/test"
for script in check.sh check-par.sh check-cache.sh affected.sh; do
  [ -f "$src/tools/$script" ] && cp "$src/tools/$script" "$repo/tools/$script"
done
printf 'name: protocol\n' > "$repo/packages/protocol/pubspec.yaml"
echo "// protocol" > "$repo/packages/protocol/lib/protocol.dart"
echo "packages: {}" > "$repo/pubspec.lock"
printf '#!/usr/bin/env bash\necho "tools selftest $*" >> "${STUB_LOG:?}"\necho "RESULT: ok: stub"\n' > "$repo/tools/selftest.sh"
printf '#!/usr/bin/env bash\necho "$(basename "$PWD") $*" >> "${STUB_LOG:?}"\necho "+1: All tests passed!"\n' > "$tmp/dart"
chmod +x "$tmp/dart"
git init -q "$repo"

export STUB_LOG="$tmp/calls.txt" CHECK_DART="$tmp/dart" CHECK_FLUTTER="$tmp/dart"
unset CHECK_JOBS CHECK_FAIL_FAST CHECK_SKIP CHECK_CACHE
run() { # run <suites>: runs the copy on the stubs, storing the output in $out
  : > "$STUB_LOG"
  bash "$repo/tools/check.sh" "$@" > "$out" 2>&1 || true
}
tools_runs() { grep -c '^tools selftest' "$STUB_LOG"; }
tools_rows() { grep -cE '^tools'$'\t' "$cache" 2> /dev/null; }

# Case 1: a first run runs the tools suite; the control suite runs and is recorded.
run protocol tools
if [ "$(tools_runs)" = 1 ] && grep -qE '^protocol'$'\t' "$cache"; then r=0; else r=1; fi
report "a first run runs the tools suite and records the protocol suite" "$r"

# Case 2: a second run with nothing changed runs the tools suite again, with no CACHED line and no cache row
# for it, while the protocol suite is CACHED.
run protocol tools
if [ "$(tools_runs)" = 1 ] && ! grep -qE '^CACHED +tools' "$out" && [ "$(tools_rows)" = 0 ] &&
  grep -qE '^CACHED +protocol' "$out"; then r=0; else r=1; fi
report "a second run with nothing changed runs the tools suite again (never CACHED, never recorded)" "$r"

# Case 3: the same with -j 4.
run -j 4 protocol tools
if [ "$(tools_runs)" = 1 ] && ! grep -qE '^CACHED +tools' "$out" && [ "$(tools_rows)" = 0 ]; then r=0; else r=1; fi
report "a -j 4 run with nothing changed runs the tools suite again" "$r"

if [ "$fails" -gt 0 ]; then
  echo "RESULT: $fails of $cases case(s) failed"
  exit 1
fi
echo "RESULT: ok: $cases case(s) passed"
exit 0
