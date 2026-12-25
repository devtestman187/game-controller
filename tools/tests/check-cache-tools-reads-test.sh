#!/usr/bin/env bash
# Tests the key of the tools suite in tools/check-cache.sh when tools/tests/outside-reads.txt pins its outside
# reads: tools/, the listed paths and the four check files. A change elsewhere leaves it CACHED; a script with no
# row keys the whole repo. (check-cache-tools-test.sh covers the whole-repo key, with no table.)
#
#   bash tools/tests/check-cache-tools-reads-test.sh
#
# The copy is a temp git repo with the check scripts, affected.sh, a stub tools/selftest.sh that logs one line to
# STUB_LOG, a protocol package, docs and newgame folders. Prints PASS <case> / FAIL <case>; exits 1 on a failure.
set -u

cd "$(dirname "$0")/../.." || exit 2
src="$(pwd)"
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/check-cache-reads-XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT
export TMPDIR="$tmp/tmp" # check.sh keeps its per-check logs here, removed with $tmp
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

mkdir -p "$repo/tools/tests" "$repo/packages/protocol/lib" "$repo/docs" "$repo/newgame"
for script in check.sh check-par.sh check-cache.sh check-memory.sh affected.sh affected-reads.sh; do
  cp "$src/tools/$script" "$repo/tools/$script"
done
printf 'name: protocol\n' > "$repo/packages/protocol/pubspec.yaml"
echo "// protocol" > "$repo/packages/protocol/lib/protocol.dart"
echo "packages: {}" > "$repo/pubspec.lock"
echo "guide" > "$repo/docs/guide.md"
echo "other" > "$repo/docs/other.md"
echo "game" > "$repo/newgame/a.gd"
echo "exit 0" > "$repo/tools/tests/one-test.sh"
printf 'one-test.sh | docs/guide.md packages/*/lib | the test case\n' > "$repo/tools/tests/outside-reads.txt"
cat > "$repo/tools/selftest.sh" << 'EOF'
#!/usr/bin/env bash
echo "tools selftest $*" >> "${STUB_LOG:?}"
echo "RESULT: ok: stub"
EOF
echo ".dart_tool/" > "$repo/.gitignore"
git init -q "$repo"
git -C "$repo" add .gitignore docs newgame packages pubspec.lock tools 2> /dev/null

export STUB_LOG="$tmp/calls.txt" CHECK_DART=true CHECK_FLUTTER=true
unset CHECK_JOBS CHECK_FAIL_FAST CHECK_SKIP CHECK_CACHE
run() {
  : > "$STUB_LOG"
  (cd "$repo" && bash tools/check.sh tools) > "$out" 2>&1 || true
}
ran() { [ "$(grep -c '^tools selftest' "$STUB_LOG")" = 1 ] && ! grep -qE '^CACHED +tools' "$out"; }
cached() { [ "$(grep -c '^tools selftest' "$STUB_LOG")" = 0 ] && grep -qE '^CACHED +tools' "$out"; }

# changed <case> <ran | cached> <file>: after a recorded pass, append to the file and see what the next run does.
changed() {
  run
  echo "change $RANDOM$RANDOM" >> "$repo/$3"
  run
  local r=1
  "$2" && r=0
  report "$1" "$r"
}

run
if ran; then r=0; else r=1; fi
report "a first run runs the tools suite" "$r"
changed "a changed listed file reruns tools" ran docs/guide.md
changed "a changed file under a listed wildcard folder reruns tools" ran packages/protocol/lib/protocol.dart
run
mkdir -p "$repo/packages/extra/lib" && echo "// new" > "$repo/packages/extra/lib/new.dart"
run
if ran; then r=0; else r=1; fi
report "a new package's lib file reruns tools" "$r"
changed "a changed file under tools/ reruns tools" ran tools/tests/one-test.sh
changed "a changed newgame/ file leaves tools CACHED" cached newgame/a.gd
changed "a changed unlisted docs file leaves tools CACHED" cached docs/other.md
changed "a changed unlisted package file leaves tools CACHED" cached packages/protocol/pubspec.yaml
echo "exit 0" > "$repo/tools/tests/two-test.sh" # no row
changed "with a script that has no row, a newgame/ change reruns tools" ran newgame/a.gd
changed "with a script that has no row, an unlisted docs change reruns tools" ran docs/other.md

if [ "$fails" -gt 0 ]; then
  echo "RESULT: $fails of $cases case(s) failed"
  exit 1
fi
echo "RESULT: ok: $cases case(s) passed"
exit 0
