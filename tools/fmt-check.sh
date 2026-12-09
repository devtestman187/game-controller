#!/usr/bin/env bash
# The format step of tools/check.sh: checks the formatting of the Dart files git knows (tracked, changed
# and new untracked ones) under controller_app, tv_test_app, packages and assets. Gitignored files, such
# as a build/probe test, are never checked. Run from the repo root.
#
#   bash tools/fmt-check.sh
#
# The files go to `dart format --output=none --set-exit-if-changed` in batches of at most 200 files and
# 7000 characters of command line (Windows runs dart through cmd.exe, whose limit is 8191). A failing batch
# does not stop the others, so every "Changed <file>" line prints; the script then exits 1.
set -u

# The list goes to a temp file so git's exit status can be checked (a pipe would hide it).
list="$(mktemp)" || { echo "FAIL fmt-check: could not create a temp file"; exit 1; }
trap 'rm -f "$list"' EXIT
if ! git ls-files -z -co --exclude-standard -- 'controller_app/*.dart' 'tv_test_app/*.dart' 'packages/*.dart' 'assets/*.dart' > "$list"; then
  echo "FAIL fmt-check: git ls-files failed, so the Dart files could not be listed"
  exit 1
fi
# Tracked files deleted from disk (listed by ls-files, not staged) are dropped: dart format would fail on them.
files=()
while IFS= read -r -d '' f; do
  [ -f "$f" ] && files+=("$f")
done < "$list"
# No files at all is a pass, and dart is not run.
[ "${#files[@]}" -eq 0 ] && exit 0
printf '%s\0' "${files[@]}" | xargs -0 -r -n 200 -s 7000 dart format --output=none --set-exit-if-changed
rc=$?
# xargs exits 123 when any batch failed (1-125 on other trouble).
[ "$rc" = 0 ] && exit 0
exit 1
