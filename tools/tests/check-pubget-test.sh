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
child_file="$tmp/child.txt" # the hung stub's ping: "<pid> <winpid>", written by the stub
trap 'kill_child; rm -rf "$tmp"' EXIT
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
    if [ "${STUB_PUBGET_CHILD:-0}" = 1 ]; then # a child, not exec: as flutter's bin/dart starts dart.exe
      ping -n 60 127.0.0.1 > /dev/null 2>&1 &
      p=$!
      echo "$p $(cat /proc/$p/winpid 2> /dev/null)" > "${STUB_CHILD_FILE:?}.tmp" && mv "${STUB_CHILD_FILE}.tmp" "$STUB_CHILD_FILE"
      wait "$p"
      exit 0
    fi
    if [ "${STUB_PUBGET_SLOW:-0}" = 1 ]; then sleep 3; exit 0; fi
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
child_alive() { # child_alive: 0 while the stub's ping (its pid in $child_file) still runs
  local msys win
  read -r msys win < "$child_file" 2> /dev/null || return 1
  if [ -n "$win" ] && command -v tasklist > /dev/null 2>&1; then
    tasklist //FI "PID eq $win" //NH 2> /dev/null | grep -qi 'ping'
  else
    kill -0 "$msys" 2> /dev/null
  fi
}
kill_child() { # kill the stub's ping by its Windows pid, if one was recorded; never fails
  local msys win
  [ -f "$child_file" ] || return 0
  read -r msys win < "$child_file" 2> /dev/null
  if [ -n "$win" ] && command -v taskkill > /dev/null 2>&1; then taskkill //T //F //PID "$win" > /dev/null 2>&1; fi
  [ -n "$msys" ] && kill -9 "$msys" 2> /dev/null
  return 0
}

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

# Case 5: a hung pub get with a native child (ping, as dart.exe runs under flutter) is cut off at CHECK_PUBGET_MAX_S (2 s):
# the timed-out FAIL line, exit 1, the lock freed, and no ping of the stub still running.
rm -f "$pkg" "$child_file"
export STUB_PUBGET_CHILD=1 STUB_CHILD_FILE="$child_file" CHECK_PUBGET_MAX_S=2
run format
if [ "$rc" = 1 ] && grep -qF 'FAIL check: dart pub get timed out after 2s' "$out" &&
  ! grep -qE '^dart format' "$STUB_LOG" && [ ! -e "$MACHINE_LOCK_DIR" ] && [ -s "$child_file" ] && ! child_alive; then r=0; else r=1; fi
report "hung pub get with a native child: timed-out FAIL, exit 1, lock freed, child gone" "$r"
kill_child
rm -f "$child_file"
unset STUB_PUBGET_CHILD CHECK_PUBGET_MAX_S

# Case 6: no limit (CHECK_PUBGET_MAX_S=0) and a pub get that takes 3 s and exits 0: pub get passes, no timed-out line.
rm -f "$pkg"
export STUB_PUBGET_SLOW=1 CHECK_PUBGET_MAX_S=0
run format
if [ "$rc" = 0 ] && [ "$(pub_count)" = 1 ] && ! grep -qF 'timed out' "$out" && grep -qE '^dart format' "$STUB_LOG"; then r=0; else r=1; fi
report "no limit (0) and a 3 s pub get: pub get passes, no timed-out line" "$r"
unset STUB_PUBGET_SLOW CHECK_PUBGET_MAX_S

# Case 7: INT during a hung pub get (ping child, CHECK_PUBGET_MAX_S=30): check.sh ends within 15 s of the INT,
# the ping is gone and the lock is freed. Job control (set -m) lets the background check.sh take the INT.
rm -f "$pkg" "$child_file"
export STUB_PUBGET_CHILD=1 STUB_CHILD_FILE="$child_file" CHECK_PUBGET_MAX_S=30
set -m
bash "$check" format > "$out" 2>&1 &
cpid=$!
set +m
waited=0
while [ ! -s "$child_file" ] && [ "$waited" -lt 20 ]; do sleep 1; waited=$((waited + 1)); done
kill -INT "$cpid" 2> /dev/null
ended=0
waited=0
while [ "$waited" -lt 15 ]; do
  if ! kill -0 "$cpid" 2> /dev/null; then ended=1; break; fi
  sleep 1
  waited=$((waited + 1))
done
[ "$ended" = 1 ] || kill -9 "$cpid" 2> /dev/null
wait "$cpid" 2> /dev/null
if [ "$ended" = 1 ] && [ -s "$child_file" ] && ! child_alive && [ ! -e "$MACHINE_LOCK_DIR" ]; then r=0; else r=1; fi
report "INT during a hung pub get: check.sh ends within 15 s, ping gone, lock freed" "$r"
kill_child
rm -f "$child_file"
unset STUB_PUBGET_CHILD CHECK_PUBGET_MAX_S

# Case 8: TERM during a hung pub get (ping child, CHECK_PUBGET_MAX_S=30): check.sh ends within 15 s with exit 143, the ping
# is gone and the lock is freed. No set -m here: a background job takes TERM without job control.
rm -f "$pkg" "$child_file"
export STUB_PUBGET_CHILD=1 STUB_CHILD_FILE="$child_file" CHECK_PUBGET_MAX_S=30
bash "$check" format > "$out" 2>&1 &
cpid=$!
waited=0
while [ ! -s "$child_file" ] && [ "$waited" -lt 20 ]; do sleep 1; waited=$((waited + 1)); done
kill -TERM "$cpid" 2> /dev/null
ended=0
waited=0
while [ "$waited" -lt 15 ]; do
  if ! kill -0 "$cpid" 2> /dev/null; then ended=1; break; fi
  sleep 1
  waited=$((waited + 1))
done
[ "$ended" = 1 ] || kill -9 "$cpid" 2> /dev/null
crc=0
wait "$cpid" 2> /dev/null || crc=$?
if [ "$ended" = 1 ] && [ "$crc" = 143 ] && [ -s "$child_file" ] && ! child_alive && [ ! -e "$MACHINE_LOCK_DIR" ]; then r=0; else r=1; fi
report "TERM during a hung pub get: check.sh ends within 15 s with exit 143, ping gone, lock freed" "$r"
kill_child
rm -f "$child_file"
unset STUB_PUBGET_CHILD CHECK_PUBGET_MAX_S

if [ "$fails" -gt 0 ]; then
  echo "RESULT: FAILED: $fails of $cases case(s) failed"
  exit 1
fi
echo "RESULT: ok: $cases case(s) passed"
exit 0
