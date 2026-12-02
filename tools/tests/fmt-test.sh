#!/usr/bin/env bash
# Tests the refusals of tools/fmt.sh (tools6 k3): dart format runs only on paths inside the git worktree. Each refused
# argument exits 2 with one stderr line naming it, and no file changes; a good path is formatted and exits 0.
#
#   bash tools/tests/fmt-test.sh
#
# The temp git repo holds one badly formatted file, bad.dart. victim.dart sits outside the repo in outdir, and
# lnk, a symlink inside the repo, points at outdir. Prints PASS <case> / FAIL <case> and exits 1 if any case failed.
set -u
loc=$(cd "$(dirname "$0")/../.." && pwd) || exit 2
fmt="$loc/tools/fmt.sh"
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/fmt-test-XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT
repo="$tmp/repo"
outdir="$tmp/outdir"
victim="$outdir/victim.dart"
failures=0

pass() { echo "PASS $1"; }
fail() { echo "FAIL $1: $2"; failures=$((failures + 1)); }

mkdir -p "$repo" "$outdir" || exit 2
git -C "$repo" init -q || exit 2
git -C "$repo" config user.email "fmt-test@example.invalid"
git -C "$repo" config user.name "fmt-test"
printf 'void main(){print(1);}\n' >"$repo/bad.dart"
printf 'void main(){print(2);}\n' >"$victim"
ln -s "$repo/bad.dart" "$repo/link.dart"
ln -s "$outdir" "$repo/lnk"

# refused <case> <text the line must name> [argument]...: exit 2, one stderr line naming it, no file changed
refused() {
  local name=$1 want=$2
  shift 2
  cp "$repo/bad.dart" "$tmp/bad.before" && cp "$victim" "$tmp/victim.before" || exit 2
  (cd "$repo" && bash "$fmt" "$@" >"$tmp/out.txt" 2>"$tmp/err.txt")
  local rc=$?
  local lines
  lines=$(wc -l <"$tmp/err.txt")
  if [ "$rc" -eq 2 ] && [ "$lines" -eq 1 ] && grep -qF -- "$want" "$tmp/err.txt" &&
    cmp -s "$repo/bad.dart" "$tmp/bad.before" && cmp -s "$victim" "$tmp/victim.before"; then
    pass "$name"
  else
    fail "$name" "exit $rc, $lines stderr lines: $(cat "$tmp/err.txt")"
  fi
}

refused "no argument" "no path given"
refused "empty argument" "refused ''" ""
refused "argument starting with a dash" "-check.dart" -check.dart
refused "argument starting with a slash" "/outside.dart" /outside.dart
refused "argument starting with a backslash" '\bad.dart' '\bad.dart'
refused "argument starting with a tilde" "~/bad.dart" '~/bad.dart'
refused "argument with a drive letter" "C:bad.dart" 'C:bad.dart'
refused "argument with a backslash inside" 'sub\bad.dart' 'sub\bad.dart'
refused "argument with a .. segment" "../victim.dart" ../victim.dart
refused "argument that does not exist" "nope.dart" nope.dart
refused "good and bad arguments format nothing" "../victim.dart" bad.dart ../victim.dart

if [ -L "$repo/link.dart" ]; then
  refused "argument that is a symlink" "link.dart" link.dart
else
  echo "SKIP argument that is a symlink: ln -s makes no real link here"
fi
if [ -L "$repo/lnk" ]; then
  refused "path resolving outside the repo" "lnk/victim.dart" lnk/victim.dart
else
  echo "SKIP path resolving outside the repo: ln -s makes no real link here"
fi

# A good path inside the repo is formatted: its bytes change and the exit code is 0.
cp "$repo/bad.dart" "$tmp/bad.before" || exit 2
(cd "$repo" && bash "$fmt" bad.dart >"$tmp/out.txt" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && ! cmp -s "$repo/bad.dart" "$tmp/bad.before"; then
  pass "good path is formatted"
else
  fail "good path is formatted" "exit $rc: $(cat "$tmp/out.txt")"
fi

if [ "$failures" -eq 0 ]; then exit 0; fi
exit 1
