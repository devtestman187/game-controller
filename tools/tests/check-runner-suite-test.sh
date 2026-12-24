#!/usr/bin/env bash
# Tests the separate runner suite of tools/check.sh: the frozen-runner script self-tests have their own check
# (SELFTEST_SUITE=runner) next to the tools suite (SELFTEST_SUITE=rest). The runner key covers tools/ and the
# four check files only, so an edit outside tools/ reruns the tools suite but not the runner suite; an edit under
# tools/ reruns both. Also --list, the suite commands, and CHECK_SKIP="runner" (serial and -j 2).
#
#   bash tools/tests/check-runner-suite-test.sh
#
# The copy is a temp git repo (as in check-cache-tools-test.sh): the check scripts and affected.sh under tools/,
# a stub tools/selftest.sh that logs the SELFTEST_SUITE it was given, a protocol package and a docs folder.
# Prints PASS <case> / FAIL <case>; exits 1 if any case failed.
set -u

cd "$(dirname "$0")/../.." || exit 2
src="$(pwd)"
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/check-runner-suite-XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT
export TMPDIR="$tmp/tmp"
mkdir -p "$TMPDIR" || exit 2

fails=0
cases=0
out="$tmp/out.txt"
repo="$tmp/repo"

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

mkdir -p "$repo/tools/tests" "$repo/packages/protocol/lib" "$repo/docs"
for script in check.sh check-par.sh check-cache.sh affected.sh affected-reads.sh; do
  [ -f "$src/tools/$script" ] && cp "$src/tools/$script" "$repo/tools/$script"
done
printf 'name: protocol\n' > "$repo/packages/protocol/pubspec.yaml"
echo "// protocol" > "$repo/packages/protocol/lib/protocol.dart"
echo "packages: {}" > "$repo/pubspec.lock"
echo "guide" > "$repo/docs/guide.md"
echo "runner script" > "$repo/tools/run-jobs.sh"
echo "a test" > "$repo/tools/tests/some-test.sh"
cat > "$repo/tools/selftest.sh" << 'EOF'
#!/usr/bin/env bash
echo "selftest ${SELFTEST_SUITE:-none} $* wait=${SELFTEST_LOCK_WAIT:-unset}" >> "${STUB_LOG:?}"
if [ -n "${STUB_FAIL:-}" ]; then
  echo "FAIL  stub-script-test.sh"
  exit 1
fi
echo "RESULT: ok: stub"
EOF
echo ".dart_tool/" > "$repo/.gitignore"
git init -q "$repo"
git -C "$repo" add .gitignore docs packages pubspec.lock tools 2> /dev/null

export STUB_LOG="$tmp/calls.txt" CHECK_DART=true CHECK_FLUTTER=true
unset CHECK_JOBS CHECK_FAIL_FAST CHECK_SKIP CHECK_CACHE
run() { # run <args>: runs the copy, storing the output in $out
  : > "$STUB_LOG"
  (cd "$repo" && bash tools/check.sh "$@") > "$out" 2>&1 || true
}
rest_runs() { grep -c '^selftest rest ' "$STUB_LOG"; }
runner_runs() { grep -c '^selftest runner ' "$STUB_LOG"; }
cached() { grep -qE "^CACHED +$1" "$out"; }
touch_file() { echo "# change $RANDOM$RANDOM" >> "$repo/$1"; }

# Case 1: --list shows both suites; the tools suite runs the rest, the runner suite the runner list.
run --list
if grep -qE '^tools +' "$out" && grep -qE '^runner +' "$out" &&
  grep -q 'frozen-runner script self-tests (tools/tests/runner-suite.txt)' "$out"; then r=0; else r=1; fi
report "--list shows the tools and the runner suite" "$r"

# Case 2: a first run runs each suite with its own SELFTEST_SUITE.
run tools runner
if [ "$(rest_runs)" = 1 ] && [ "$(runner_runs)" = 1 ] && grep -q '^PASS  runner' "$out"; then r=0; else r=1; fi
report "tools runs SELFTEST_SUITE=rest and runner runs SELFTEST_SUITE=runner" "$r"

# Case 2b: both suites get a lock wait, so they run one after the other instead of side by side.
if grep -qE '^selftest rest .* wait=[1-9][0-9]*$' "$STUB_LOG" && grep -qE '^selftest runner .* wait=[1-9][0-9]*$' "$STUB_LOG"; then r=0; else r=1; fi
report "tools and runner both run with SELFTEST_LOCK_WAIT set" "$r"

# Case 3: the same tree again: both CACHED.
run tools runner
if [ "$(rest_runs)" = 0 ] && [ "$(runner_runs)" = 0 ] && cached tools && cached runner; then r=0; else r=1; fi
report "a second run on the same tree is CACHED for both" "$r"

# Case 4: an edit outside tools/ reruns the tools suite, not the runner suite.
touch_file docs/guide.md
run tools runner
if [ "$(rest_runs)" = 1 ] && [ "$(runner_runs)" = 0 ] && cached runner && ! cached tools; then r=0; else r=1; fi
report "an edit outside tools/ changes the tools key but not the runner key" "$r"

# Case 5: an edit to a runner script reruns the runner suite (and the tools suite).
touch_file tools/run-jobs.sh
run tools runner
if [ "$(runner_runs)" = 1 ] && [ "$(rest_runs)" = 1 ]; then r=0; else r=1; fi
report "an edit to a runner script changes the runner key" "$r"

# Case 6: an edit to a file under tools/tests reruns the runner suite.
run tools runner
touch_file tools/tests/some-test.sh
run tools runner
if [ "$(runner_runs)" = 1 ]; then r=0; else r=1; fi
report "an edit under tools/tests changes the runner key" "$r"

# Case 7: an edit to check-cache.sh (one of the four check files) reruns the runner suite.
run tools runner
touch_file tools/check-cache.sh
run tools runner
if [ "$(runner_runs)" = 1 ]; then r=0; else r=1; fi
report "an edit to check-cache.sh changes the runner key" "$r"

# Case 8: CHECK_SKIP="runner" is accepted: the line says SKIPPED, the runner suite does not run, tools does.
rm -f "$repo/.dart_tool/check-cache.tsv"
CHECK_SKIP="runner" run tools runner
if grep -qxF 'SKIPPED runner (CHECK_SKIP)' "$out" && [ "$(runner_runs)" = 0 ] && [ "$(rest_runs)" = 1 ]; then
  CHECK_SKIP="runner" run -j 2 tools runner
  if grep -qxF 'SKIPPED runner (CHECK_SKIP)' "$out" && [ "$(runner_runs)" = 0 ]; then r=0; else r=1; fi
else r=1; fi
report "CHECK_SKIP=runner skips the runner suite (serial and -j 2)" "$r"

# Cases 9-13: a full run (no check names) where both tools and runner are due runs ONE selftest over every script
# (SELFTEST_SUITE unset) under the tools name; runner is reported as run with tools and takes no suite slot.
# The other suites are skipped (CHECK_SKIP) so the stubs of the toolchain checks stay out of the way.
others="format analyze waits protocol connection metrics kit look arena puzzle host phone tv"
all_calls() { grep -c '^selftest none -j 4 wait=[1-9][0-9]*$' "$STUB_LOG"; }
total_calls() { grep -c '^selftest ' "$STUB_LOG"; }
cache_rows() { # tools/runner rows in the cache file; 0 when the file is missing
  [ -f "$repo/.dart_tool/check-cache.tsv" ] || { echo 0; return 0; }
  grep -cE "^(tools|runner)[[:space:]]" "$repo/.dart_tool/check-cache.tsv" || true
}

# Case 9: serial, both due: one call over all scripts, a "run with tools" line, and both keys recorded.
rm -f "$repo/.dart_tool/check-cache.tsv"
CHECK_SKIP="$others" run
if [ "$(total_calls)" = 1 ] && [ "$(all_calls)" = 1 ] && grep -qE '^PASS  tools' "$out" &&
  grep -qE '^PASS  runner +\(run with tools' "$out"; then
  CHECK_SKIP="$others" run
  if [ "$(total_calls)" = 0 ] && cached tools && cached runner; then r=0; else r=1; fi
else r=1; fi
report "both due runs one selftest over all scripts and records both keys (serial)" "$r"

# Case 10: -j 2, both due: the same, and runner never gets a suite slot (no runner log in the run's folder).
rm -f "$repo/.dart_tool/check-cache.tsv"
CHECK_SKIP="$others" run -j 2
newest="$(ls -d "$TMPDIR"/thumbparty-check-* | sort | tail -1)"
if [ "$(total_calls)" = 1 ] && [ "$(all_calls)" = 1 ] && grep -qE '^PASS  runner +\(run with tools' "$out" &&
  [ ! -e "$newest/runner.log" ] && [ -e "$newest/tools.log" ] && [ "$(cache_rows)" = 2 ]; then r=0; else r=1; fi
report "both due runs as one pool with no runner slot (-j 2)" "$r"

# Case 11: the merged run fails: the failure shows under tools, and neither key is recorded.
rm -f "$repo/.dart_tool/check-cache.tsv"
STUB_FAIL=1 CHECK_SKIP="$others" run
if [ "$(total_calls)" = 1 ] && grep -qE '^FAIL  tools' "$out" && ! grep -qE '^PASS  runner' "$out" &&
  grep -q 'stub-script-test.sh' "$out" && [ "$(cache_rows)" = 0 ]; then
  CHECK_SKIP="$others" run
  if [ "$(all_calls)" = 1 ] && [ "$(total_calls)" = 1 ]; then r=0; else r=1; fi
else r=1; fi
report "a failed merged run shows under tools and records neither key" "$r"

# Case 12: only tools is due (runner cached): today's filtered run, SELFTEST_SUITE=rest.
rm -f "$repo/.dart_tool/check-cache.tsv"
CHECK_SKIP="$others" run
touch_file docs/guide.md
CHECK_SKIP="$others" run
if [ "$(total_calls)" = 1 ] && [ "$(rest_runs)" = 1 ] && cached runner && ! cached tools; then r=0; else r=1; fi
report "only tools due keeps the filtered rest run" "$r"

# Case 13: --no-cache, both due: one call over all scripts.
CHECK_SKIP="$others" run --no-cache
if [ "$(total_calls)" = 1 ] && [ "$(all_calls)" = 1 ] && grep -qE '^PASS  runner +\(run with tools' "$out"; then r=0; else r=1; fi
report "--no-cache with both due runs one selftest over all scripts" "$r"

if [ "$fails" -gt 0 ]; then
  echo "RESULT: $fails of $cases case(s) failed"
  exit 1
fi
echo "RESULT: ok: $cases case(s) passed"
exit 0
