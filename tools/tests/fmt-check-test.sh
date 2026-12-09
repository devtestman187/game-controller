#!/usr/bin/env bash
# Tests tools/fmt-check.sh, the format step of tools/check.sh: it checks the formatting of the Dart files git
# knows (tracked, changed and new untracked ones, never gitignored folders such as build/probe), in batches of
# at most 200 files and under 8000 characters of command line (Windows cmd.exe limit is 8191), and fails when
# any batch fails.
#
#   bash tools/tests/fmt-check-test.sh
#
# A stub `dart` first on PATH logs each call to STUB_LOG: a "CALL" line, a "LEN <n>" line (the command length:
# "dart" plus every argument, one space between words), then one line per argument. It
# prints "Changed <file>" and exits 1 when a file named *unformatted* is among the arguments; a folder
# argument counts every *unformatted* file under it, like the real formatter walking the folder. The old
# command line of check.sh runs against the same stub as a control.
# Prints PASS <case> / FAIL <case> and exits 1 if any case failed.
set -u

cd "$(dirname "$0")/../.." || exit 2
src="$(pwd)"
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/fmt-check-XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT

fails=0
cases=0
out="$tmp/out.txt"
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

mkdir -p "$tmp/bin"
cat > "$tmp/bin/dart" <<'STUB'
#!/usr/bin/env bash
{
  echo CALL
  len=4
  for a in "$@"; do len=$((len + 1 + ${#a})); done
  echo "LEN $len"
  for a in "$@"; do echo "$a"; done
} >> "${STUB_LOG:?}"
# The file name is cut with ${a##*/}, not basename: a fork per argument took about 12 s for 450 files.
rc=0
for a in "$@"; do
  case "$a" in
    format | --output=none | --set-exit-if-changed) continue ;;
  esac
  if [ -d "$a" ]; then
    while IFS= read -r f; do echo "Changed $f"; rc=1; done < <(find "$a" -type f -name '*unformatted*')
  else
    case "${a##*/}" in *unformatted*) echo "Changed $a"; rc=1 ;; esac
  fi
done
exit "$rc"
STUB
chmod +x "$tmp/bin/dart"
export PATH="$tmp/bin:$PATH"
export STUB_LOG="$tmp/calls.txt"

# fresh_repo <name>: an empty git repo in $tmp/<name> with fmt-check.sh copied in (when it exists), cwd inside it.
fresh_repo() {
  repo="$tmp/$1"
  mkdir -p "$repo/tools" "$repo/packages/x/lib" "$repo/controller_app" "$repo/tv_test_app" "$repo/assets"
  [ -f "$src/tools/fmt-check.sh" ] && cp "$src/tools/fmt-check.sh" "$repo/tools/fmt-check.sh"
  cd "$repo" || exit 2
  git init -q . > /dev/null 2>&1
  printf 'build/\n' > .gitignore
  : > "$STUB_LOG"
}
run_fmt() { # run_fmt: runs the script from the repo root, storing rc and out
  rc=0
  bash tools/fmt-check.sh > "$out" 2>&1 || rc=$?
}
old_cmd() { # the format command check.sh ran before fmt-check.sh
  rc=0
  dart format --output=none --set-exit-if-changed controller_app tv_test_app packages assets > "$out" 2>&1 || rc=$?
}

# Case (a): an unformatted file only in a gitignored build/probe folder.
fresh_repo a
mkdir -p packages/x/build/probe
: > packages/x/build/probe/unformatted_probe.dart
: > packages/x/lib/good.dart
old_cmd
old_rc=$rc
run_fmt
if [ "$old_rc" != 0 ] && [ "$rc" = 0 ] && ! grep -q 'unformatted' "$STUB_LOG"; then r=0; else r=1; fi
report "an unformatted file only under gitignored build/probe fails the old command but passes fmt-check.sh" "$r"

# Case (b): an unformatted tracked file fails, and the dart output still prints.
fresh_repo b
: > packages/x/lib/unformatted_a.dart
: > packages/x/lib/fine.dart
git add packages/x/lib/unformatted_a.dart packages/x/lib/fine.dart > /dev/null 2>&1
run_fmt
if [ "$rc" != 0 ] && grep -q 'Changed packages/x/lib/unformatted_a.dart' "$out"; then r=0; else r=1; fi
report "an unformatted tracked file under packages/x/lib fails fmt-check.sh and its Changed line prints" "$r"

# Case (c): a path with a space reaches dart intact.
fresh_repo c
: > "packages/x/lib/my file.dart"
run_fmt
if [ "$rc" = 0 ] && grep -qxF 'packages/x/lib/my file.dart' "$STUB_LOG"; then r=0; else r=1; fi
report "a path containing a space is passed to dart as one argument" "$r"

# Case (d): 450 files make at least 3 calls of at most 200 files each, and every file is seen.
fresh_repo d
i=0
while [ "$i" -lt 450 ]; do
  : > "packages/x/lib/f$i.dart"
  i=$((i + 1))
done
run_fmt
calls="$(grep -c '^CALL$' "$STUB_LOG")"
# Per call: the lines after CALL minus the three option words (format, --output=none, --set-exit-if-changed).
max_args="$(awk '/^CALL$/ { if (n > m) m = n; n = 0; next } /^LEN / { next } { n++ } END { if (n > m) m = n; print m - 3 }' "$STUB_LOG")"
seen="$(grep -c '^packages/x/lib/f[0-9]*\.dart$' "$STUB_LOG")"
if [ "$rc" = 0 ] && [ "$calls" -ge 3 ] && [ "$max_args" -le 200 ] && [ "$seen" = 450 ]; then r=0; else r=1; fi
echo "INFO d: $calls calls, at most $max_args files per call, $seen files seen"
report "450 files run in at least 3 dart calls of at most 200 files, all 450 seen, exit 0" "$r"

# Case (e): a failing batch in the middle fails the script.
fresh_repo e
i=0
while [ "$i" -lt 450 ]; do
  : > "packages/x/lib/g$i.dart"
  i=$((i + 1))
done
# git ls-files sorts by path (g0, g1, g10, g100 ... about 110 names per leading digit), so this
# name sits near position 230: in the second of three batches.
: > packages/x/lib/g30_unformatted.dart
run_fmt
if [ "$rc" != 0 ] && grep -q 'Changed packages/x/lib/g30_unformatted.dart' "$out"; then r=0; else r=1; fi
report "a failing batch in the middle makes the script exit non-zero and its Changed line prints" "$r"

# Case (f): 120 files under one long folder (about 64 characters): one call with all of them would be over 8000.
# Before the -s cap this case was red (one call of 10737 characters).
fresh_repo f
dn=abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789ab
mkdir -p "packages/x/lib/$dn"
i=0
while [ "$i" -lt 120 ]; do
  : > "packages/x/lib/$dn/f$i.dart"
  i=$((i + 1))
done
run_fmt
calls="$(grep -c '^CALL$' "$STUB_LOG")"
maxlen="$(awk '/^LEN / { if ($2 + 0 > m) m = $2 + 0 } END { print m + 0 }' "$STUB_LOG")"
seen="$(grep -c "^packages/x/lib/$dn/f[0-9]*\.dart$" "$STUB_LOG")"
if [ "$rc" = 0 ] && [ "$maxlen" -lt 8000 ] && [ "$seen" = 120 ]; then r=0; else r=1; fi
echo "INFO f: $calls calls, longest command $maxlen characters, $seen of 120 files seen"
report "120 long-path files: every dart command line is under 8000 characters, all 120 seen, exit 0" "$r"

# Case (g): a tracked file deleted from disk but not staged is not passed to dart; the step passes.
fresh_repo g
: > packages/x/lib/gone.dart
: > packages/x/lib/kept.dart
git add packages/x/lib/gone.dart packages/x/lib/kept.dart > /dev/null 2>&1
rm packages/x/lib/gone.dart
run_fmt
if [ "$rc" = 0 ] && ! grep -qxF 'packages/x/lib/gone.dart' "$STUB_LOG" && grep -qxF 'packages/x/lib/kept.dart' "$STUB_LOG"; then r=0; else r=1; fi
report "a tracked .dart file deleted from disk but not staged is not passed to dart, and the step passes" "$r"

# Case (h): no .dart files at all: the step passes and dart is never called.
fresh_repo h
: > packages/x/lib/notes.txt
run_fmt
if [ "$rc" = 0 ] && ! grep -q '^CALL$' "$STUB_LOG"; then r=0; else r=1; fi
report "no .dart files at all: the step passes and dart is never called" "$r"

# Case (i): git ls-files fails (a stub git that exits 1): the step fails with a clear message, dart never called.
fresh_repo i
: > packages/x/lib/fine.dart
mkdir -p "$tmp/gitfail"
printf '#!/usr/bin/env bash\nexit 1\n' > "$tmp/gitfail/git"
chmod +x "$tmp/gitfail/git"
rc=0
PATH="$tmp/gitfail:$PATH" bash tools/fmt-check.sh > "$out" 2>&1 || rc=$?
if [ "$rc" != 0 ] && grep -q 'git ls-files failed' "$out" && ! grep -q '^CALL$' "$STUB_LOG"; then r=0; else r=1; fi
report "git ls-files failing makes the step FAIL with a clear message, and dart is never called" "$r"

cd "$src" || exit 2
if [ "$fails" -gt 0 ]; then
  echo "RESULT: FAILED: $fails of $cases case(s) failed"
  exit 1
fi
echo "RESULT: ok: $cases case(s) passed"
exit 0
