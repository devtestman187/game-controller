#!/usr/bin/env bash
# Tests the whole-tree key of the tools suite in tools/check-cache.sh. The tools tests read repo files outside
# tools/ (docs, workflow files, every pubspec.yaml, the whole tree for tv-word), so the suite's key hashes every
# file `git ls-files -co --exclude-standard` lists in the repo (plus pubspec.lock and the check scripts): any
# change anywhere reruns it, and only a same-tree run is skipped. Also the stale-pass race: a suite that passes
# is recorded only when its key is the same after the run as before it (an edit made during the run is not
# recorded), on the serial path and on the -j path.
#
#   bash tools/tests/check-cache-tools-test.sh
#
# The copy is a temp git repo: check.sh, check-par.sh, check-cache.sh and affected.sh under tools/, a stub
# tools/selftest.sh (the tools suite's command), a protocol package and a docs folder. The dart stub (CHECK_DART)
# and the selftest stub log one line each to STUB_LOG; STUB_FAIL=1 makes the selftest stub fail, STUB_EDIT_FILE
# and STUB_DART_EDIT name a file the selftest or dart stub appends to while it runs. Prints PASS <case> / FAIL
# <case>; exits 1 if any case failed.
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
cache="$repo/.git/check-memory.tsv"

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

mkdir -p "$repo/tools" "$repo/packages/protocol/lib" "$repo/packages/protocol/test" "$repo/docs"
for script in check.sh check-par.sh check-cache.sh check-memory.sh affected.sh affected-reads.sh; do
  [ -f "$src/tools/$script" ] && cp "$src/tools/$script" "$repo/tools/$script"
done
printf 'name: protocol\n' > "$repo/packages/protocol/pubspec.yaml"
echo "// protocol" > "$repo/packages/protocol/lib/protocol.dart"
echo "packages: {}" > "$repo/pubspec.lock"
echo "guide" > "$repo/docs/guide.md"
echo "old" > "$repo/docs/old.md"
cat > "$repo/tools/selftest.sh" << 'EOF'
#!/usr/bin/env bash
echo "tools selftest $*" >> "${STUB_LOG:?}"
if [ -n "${STUB_EDIT_FILE:-}" ]; then echo "edit during the run" >> "$STUB_EDIT_FILE"; fi
if [ "${STUB_FAIL:-0}" = 1 ]; then echo "RESULT: failed: stub"; exit 1; fi
echo "RESULT: ok: stub"
EOF
cat > "$tmp/dart" << 'EOF'
#!/usr/bin/env bash
echo "$(basename "$PWD") $*" >> "${STUB_LOG:?}"
if [ -n "${STUB_DART_EDIT:-}" ]; then echo "edit during the run" >> "$STUB_DART_EDIT"; fi
echo "+1: All tests passed!"
EOF
chmod +x "$tmp/dart"
echo ".dart_tool/" > "$repo/.gitignore" # as in the real repo: the cache file itself is not part of any key
git init -q "$repo"
git -C "$repo" add .gitignore docs/old.md packages pubspec.lock tools 2> /dev/null

export STUB_LOG="$tmp/calls.txt" CHECK_DART="$tmp/dart" CHECK_FLUTTER="$tmp/dart"
unset CHECK_JOBS CHECK_FAIL_FAST CHECK_SKIP CHECK_CACHE STUB_FAIL STUB_EDIT_FILE STUB_DART_EDIT
run() { # run <args>: runs the copy on the stubs, storing the output in $out
  : > "$STUB_LOG"
  (cd "$repo" && bash tools/check.sh "$@") > "$out" 2>&1 || true
}
tools_runs() { grep -c '^tools selftest' "$STUB_LOG"; }
protocol_runs() { grep -c '^protocol ' "$STUB_LOG"; }
rows() { if [ -f "$cache" ]; then grep -cE "^$1"$'\t' "$cache"; else echo 0; fi; } # rows of a suite in the cache
tools_rows() { rows tools; }
protocol_rows() { rows protocol; }
tools_cached() { grep -qE '^CACHED +tools' "$out"; }
touch_file() { echo "change $RANDOM$RANDOM" >> "$repo/$1"; }

# reruns <case> <args...>: the tools suite ran (not CACHED), and an identical run right after it is CACHED.
reruns() {
  local name="$1" r=1
  shift
  run "$@"
  if [ "$(tools_runs)" = 1 ] && ! tools_cached; then
    run "$@"
    if [ "$(tools_runs)" = 0 ] && tools_cached; then r=0; fi
  fi
  report "$name" "$r"
}

# Case 1: a first run runs the tools suite and records it, with the control suite.
run protocol tools
if [ "$(tools_runs)" = 1 ] && [ "$(tools_rows)" = 1 ] && [ "$(protocol_rows)" = 1 ]; then r=0; else r=1; fi
report "a first run runs the tools suite and records it" "$r"

# Case 2: the same tree again: the tools suite is CACHED and does not run.
run protocol tools
if [ "$(tools_runs)" = 0 ] && tools_cached && grep -qE '^CACHED +protocol' "$out"; then r=0; else r=1; fi
report "a second run on the same tree is CACHED (the tools suite does not run)" "$r"

# Cases 3-6: any change anywhere reruns it, then the next same-tree run is CACHED again.
touch_file packages/protocol/lib/protocol.dart
reruns "an edit in a package file reruns the tools suite" protocol tools
touch_file docs/guide.md
reruns "an edit in a docs file reruns the tools suite" protocol tools
echo "new" > "$repo/docs/new.md" # untracked
reruns "a new untracked file reruns the tools suite" protocol tools
rm "$repo/docs/old.md" # tracked, now deleted
reruns "a deleted file reruns the tools suite" protocol tools

# Case 7: a failed tools run is never recorded: the next run on the same tree runs it again.
touch_file docs/guide.md
STUB_FAIL=1 run tools
if [ "$(tools_runs)" = 1 ] && grep -q '^FAIL  tools' "$out"; then
  run tools
  if [ "$(tools_runs)" = 1 ] && ! tools_cached && grep -q '^PASS  tools' "$out"; then r=0; else r=1; fi
else r=1; fi
report "a failed tools run is never recorded" "$r"

# Case 8: --no-cache and CHECK_CACHE=0 run it on a tree that is recorded as passing.
run tools
if [ "$(tools_runs)" = 0 ] && tools_cached; then
  run --no-cache tools
  if [ "$(tools_runs)" = 1 ] && ! tools_cached; then
    CHECK_CACHE=0 run tools
    if [ "$(tools_runs)" = 1 ] && ! tools_cached; then r=0; else r=1; fi
  else r=1; fi
else r=1; fi
report "--no-cache and CHECK_CACHE=0 run the tools suite on a recorded tree" "$r"

# Case 9: the same with -j 2: CACHED on the same tree, rerun after an edit.
run -j 2 protocol tools
if [ "$(tools_runs)" = 0 ] && tools_cached; then
  touch_file packages/protocol/lib/protocol.dart
  run -j 2 protocol tools
  if [ "$(tools_runs)" = 1 ] && ! tools_cached; then
    run -j 2 protocol tools
    if [ "$(tools_runs)" = 0 ] && tools_cached; then r=0; else r=1; fi
  else r=1; fi
else r=1; fi
report "a -j 2 run: CACHED on the same tree, rerun after an edit" "$r"

# Case 10: stale-pass race, serial: an edit made while the tools suite runs is not recorded; after the edit is
# undone, the tree equals the one the key was taken on, and the suite must still run (it was not tested there).
rm -f "$cache"
cp "$repo/docs/guide.md" "$tmp/guide.orig"
STUB_EDIT_FILE=docs/guide.md run tools
if [ "$(tools_runs)" = 1 ] && [ "$(tools_rows)" = 0 ]; then
  cp "$tmp/guide.orig" "$repo/docs/guide.md"
  run tools
  if [ "$(tools_runs)" = 1 ] && ! tools_cached; then r=0; else r=1; fi
else r=1; fi
report "an edit made while the tools suite runs is not recorded (serial)" "$r"

# Case 11: the same with -j 2; the control suite, which the edit does not touch, is still recorded.
rm -f "$cache"
cp "$repo/docs/guide.md" "$tmp/guide.orig"
STUB_EDIT_FILE=docs/guide.md run -j 2 protocol tools
if [ "$(tools_runs)" = 1 ] && [ "$(tools_rows)" = 0 ] && [ "$(protocol_rows)" = 1 ]; then
  cp "$tmp/guide.orig" "$repo/docs/guide.md"
  run -j 2 protocol tools
  if [ "$(tools_runs)" = 1 ] && ! tools_cached; then r=0; else r=1; fi
else r=1; fi
report "an edit made while the tools suite runs is not recorded (-j 2)" "$r"

# Case 12: a package suite is covered too: an edit made while it runs is not recorded (serial, then -j 2).
rm -f "$cache"
cp "$repo/packages/protocol/lib/protocol.dart" "$tmp/protocol.orig"
STUB_DART_EDIT="$repo/packages/protocol/lib/protocol.dart" run protocol
if [ "$(protocol_runs)" = 1 ] && [ "$(protocol_rows)" = 0 ]; then
  cp "$tmp/protocol.orig" "$repo/packages/protocol/lib/protocol.dart"
  run protocol
  if [ "$(protocol_runs)" = 1 ] && ! grep -qE '^CACHED +protocol' "$out"; then r=0; else r=1; fi
else r=1; fi
report "an edit made while a package suite runs is not recorded (serial)" "$r"

rm -f "$cache"
STUB_DART_EDIT="$repo/packages/protocol/lib/protocol.dart" run -j 2 protocol
if [ "$(protocol_runs)" = 1 ] && [ "$(protocol_rows)" = 0 ]; then r=0; else r=1; fi
report "an edit made while a package suite runs is not recorded (-j 2)" "$r"

if [ "$fails" -gt 0 ]; then
  echo "RESULT: $fails of $cases case(s) failed"
  exit 1
fi
echo "RESULT: ok: $cases case(s) passed"
exit 0
