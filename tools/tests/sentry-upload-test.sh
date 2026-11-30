#!/usr/bin/env bash
# Tests tools/sentry-upload.sh with a fake sentry-cli (no network, no real upload): the
# upload arguments, the file count, the skipped missing paths, the failure exits, and
# that the auth token never reaches the output.
#
#   bash tools/tests/sentry-upload-test.sh
#
# Prints PASS <case> / FAIL <case> and exits 1 if any case failed.
set -u

cd "$(dirname "$0")/../.." || exit 2
real="$(pwd)"
script="$real/tools/sentry-upload.sh"
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/sentry-upload-XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT

fake="$tmp/fake-sentry-cli"
calls="$tmp/calls.log"
seen="$tmp/seen.txt"
token="tok-SECRET-123"
dir="$tmp/symbols"
empty="$tmp/empty"
missing="$tmp/missing"
mkdir -p "$dir" "$empty" || exit 2
printf 'a' > "$dir/a.sym"
printf 'b' > "$dir/b.sym"

fails=0
cases=0
pass() { echo "PASS $1"; }
fail() { echo "FAIL $1"; fails=$((fails + 1)); }

# The fake sentry-cli appends its arguments to $FAKE_LOG and exits with $FAKE_RC (default 0).
cat > "$fake" <<'EOF'
#!/usr/bin/env bash
echo "$*" >> "$FAKE_LOG"
exit "${FAKE_RC:-0}"
EOF
chmod +x "$fake"

export FAKE_LOG="$calls" SENTRY_CLI="$fake" SENTRY_AUTH_TOKEN="$token"
unset SENTRY_ORG

# run <args...>: the real script with the fake; sets rc and out, and keeps the output and
# the fake's log in $seen for the token check. Environment comes from the caller.
run() {
  rm -f "$calls"
  out="$(bash "$script" "$@" 2>&1)"
  rc=$?
  printf '%s\n' "$out" >> "$seen"
  if [ -f "$calls" ]; then cat "$calls" >> "$seen"; fi
}

ncalls() { if [ -f "$calls" ]; then wc -l < "$calls" | tr -d ' '; else echo 0; fi; }

# expect <case> <want> <got>: passes when the two values are equal.
expect() {
  cases=$((cases + 1))
  if [ "$2" = "$3" ]; then
    pass "$1"
  else
    fail "$1"
    printf '    want: [%s]\n    got:  [%s]\n' "$2" "$3"
  fi
}

# expect_prefix <case> <prefix> <got>: passes when <got> starts with <prefix>.
expect_prefix() {
  cases=$((cases + 1))
  case "$3" in
    "$2"*) pass "$1" ;;
    *)
      fail "$1"
      printf '    want prefix: [%s]\n    got:         [%s]\n' "$2" "$3"
      ;;
  esac
}

want_call="debug-files upload --wait --org thumbparty --project thumbparty-phone $dir"

# (a) one dir with two files: one upload of that dir, counted as two files.
run thumbparty-phone "$dir"
expect "a: one dir with two files exits 0" "0" "$rc"
expect "a: output is the ok line with 2 files" "upload ok thumbparty-phone 2 files" "$out"
expect "a: fake sentry-cli called once with the dir" "1" "$(ncalls)"
expect "a: fake sentry-cli gets the upload arguments" "$want_call" "$(cat "$calls" 2>/dev/null)"

# (b) a missing path and one existing dir: the missing path is skipped.
run thumbparty-phone "$missing" "$dir"
expect "b: missing path is skipped, exit 0" "0" "$rc"
expect "b: only the existing dir is counted, 2 files" "upload ok thumbparty-phone 2 files" "$out"
expect "b: only the existing dir is passed to the fake" "$want_call" "$(cat "$calls" 2>/dev/null)"

# (c) only missing or empty paths: nothing to upload, so no call.
run thumbparty-phone "$missing" "$empty"
expect "c: only missing or empty paths exits 1" "1" "$rc"
expect_prefix "c: only missing or empty paths prints upload FAILED" "upload FAILED thumbparty-phone" "$out"
expect "c: fake sentry-cli is never called" "0" "$(ncalls)"

# (d) sentry-cli fails: the script reports it and exits 1.
FAKE_RC=1 run thumbparty-phone "$dir"
expect "d: sentry-cli non-zero exits 1" "1" "$rc"
expect_prefix "d: sentry-cli non-zero prints upload FAILED" "upload FAILED thumbparty-phone" "$out"
expect "d: fake sentry-cli is called once" "1" "$(ncalls)"

# (e) no token, unset or empty: fail before any call.
unset SENTRY_AUTH_TOKEN
run thumbparty-phone "$dir"
export SENTRY_AUTH_TOKEN="$token"
expect "e: unset token exits 1" "1" "$rc"
expect_prefix "e: unset token prints upload FAILED" "upload FAILED" "$out"
expect "e: unset token never calls the fake" "0" "$(ncalls)"

SENTRY_AUTH_TOKEN= run thumbparty-phone "$dir"
expect "e: empty token exits 1" "1" "$rc"
expect_prefix "e: empty token prints upload FAILED" "upload FAILED" "$out"
expect "e: empty token never calls the fake" "0" "$(ncalls)"

# (f) the token value never appears in any output or in the fake's log.
cases=$((cases + 1))
if grep -qF "$token" "$seen"; then
  fail "f: the token value never appears in output or the fake's log"
else
  pass "f: the token value never appears in output or the fake's log"
fi

# (g) no arguments at all: no project, so exit 1 without a call.
run
expect "g: no project argument exits 1" "1" "$rc"
expect "g: no project argument never calls the fake" "0" "$(ncalls)"

echo "$((cases - fails)) of $cases passed"
if [ "$fails" -gt 0 ]; then exit 1; fi
exit 0
