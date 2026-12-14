#!/usr/bin/env bash
# Tests tools/check.sh's package resolution: when the workspace root has no .dart_tool/package_config.json,
# the workspace pub get runs once before format and analyze; when the file exists it does not run; a failing
# pub get prints a clear FAIL line and exits 1 with no check run.
#
#   bash tools/tests/check-pubget-test.sh
#
# check.sh is copied into a temp tree (its root is the folder above tools/), so the cases control whether
# .dart_tool/package_config.json exists and never touch the real worktree. The stubs log every
# "<command> <args>" call to STUB_LOG. Prints PASS <case> / FAIL <case>; exits 1 if any case failed.
set -u
export CHECK_CACHE=0

cd "$(dirname "$0")/../.." || exit 2
src="$(pwd)/tools/check.sh"
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/check-pubget-XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT
export TMPDIR="$tmp/tmp" # check.sh keeps its per-check logs here, removed with $tmp
mkdir -p "$TMPDIR" "$tmp/repo/tools" || exit 2
export MACHINE_LOCK_DIR="$tmp/locks/heavy" MACHINE_LOCK_POLL_S=1
unset MACHINE_LOCK_SKIP MACHINE_LOCK_OWNER MACHINE_LOCK_MAX_S CHECK_LOCK_MAX_S CHECK_MAX_S
cp "$src" "$tmp/repo/tools/check.sh" || exit 2
for f in machine-lock.sh proc-lib.sh; do # the real lock and guard, so the order and the release are real
  [ -f "$(dirname "$src")/$f" ] && cp "$(dirname "$src")/$f" "$tmp/repo/tools/$f"
done
check="$tmp/repo/tools/check.sh"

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
    sed 's/^/    > /' "$STUB_LOG"
  fi
}

# The stubs: dart logs its call; "pub get" fails when STUB_PUBGET_FAIL=1.
cat > "$tmp/dart" <<'FIXTURE'
#!/usr/bin/env bash
echo "dart $*" >> "${STUB_LOG:?}"
case "$1 ${2:-}" in
  "pub get")
    if [ "${STUB_PUBGET_HANG:-0}" = 1 ]; then exec sleep 30; fi
    if [ "${STUB_PUBGET_FAIL:-0}" = 1 ]; then echo "Resolving dependencies failed"; exit 65; fi
    ;;
esac
echo "+1: All tests passed!"
exit 0
FIXTURE
cat > "$tmp/flutter" <<'FIXTURE'
#!/usr/bin/env bash
echo "flutter $*" >> "${STUB_LOG:?}"
echo "+1: All tests passed!"
exit 0
FIXTURE
chmod +x "$tmp/dart" "$tmp/flutter"

export STUB_LOG="$tmp/calls.txt" CHECK_DART="$tmp/dart" CHECK_FLUTTER="$tmp/flutter"
rc=0
run() { # <check.sh args>
  : > "$STUB_LOG"
  rc=0
  bash "$check" "$@" > "$out" 2>&1 || rc=$?
}
pub_count() { grep -cxF 'dart pub get' "$STUB_LOG" 2> /dev/null; }
line_of() { grep -nE "$1" "$STUB_LOG" | head -1 | cut -d: -f1; }
pkg="$tmp/repo/.dart_tool/package_config.json"

# Case 1: no package_config: pub get runs once, before format.
unset STUB_PUBGET_FAIL
run format
pg="$(line_of '^dart pub get$')"
fm="$(line_of '^dart format')"
if [ "$rc" = 0 ] && [ "$(pub_count)" = 1 ] && [ -n "$pg" ] && [ -n "$fm" ] && [ "$pg" -lt "$fm" ]; then r=0; else r=1; fi
report "no package_config: the workspace pub get runs once, before format" "$r"

# Case 2: package_config present: pub get does not run.
mkdir -p "$tmp/repo/.dart_tool" && echo '{}' > "$pkg"
run format
if [ "$rc" = 0 ] && [ "$(pub_count)" = 0 ] && grep -qE '^dart format' "$STUB_LOG"; then r=0; else r=1; fi
report "package_config present: no pub get" "$r"

# Case 3: a failing pub get: a clear FAIL line, exit 1, format never runs, the heavy lock is freed.
rm -f "$pkg"
export STUB_PUBGET_FAIL=1
run format
if [ "$rc" = 1 ] && grep -qF 'FAIL check: dart pub get failed' "$out" &&
  ! grep -qE '^dart format' "$STUB_LOG" && [ ! -e "$MACHINE_LOCK_DIR" ]; then r=0; else r=1; fi
report "failing pub get: FAIL line, exit 1, no format" "$r"
unset STUB_PUBGET_FAIL

# Case 4: a hung pub get is cut off at CHECK_PUBGET_MAX_S (2 s here): a timed-out FAIL line, exit 1, no format.
rm -f "$pkg"
export STUB_PUBGET_HANG=1 CHECK_PUBGET_MAX_S=2
run format
if [ "$rc" = 1 ] && grep -qF 'FAIL check: dart pub get timed out after 2s' "$out" &&
  ! grep -qE '^dart format' "$STUB_LOG" && [ ! -e "$MACHINE_LOCK_DIR" ]; then r=0; else r=1; fi
report "hung pub get: timed-out FAIL line, exit 1, no format" "$r"
unset STUB_PUBGET_HANG CHECK_PUBGET_MAX_S

if [ "$fails" -gt 0 ]; then
  echo "RESULT: FAILED: $fails of $cases case(s) failed"
  exit 1
fi
echo "RESULT: ok: $cases case(s) passed"
exit 0
