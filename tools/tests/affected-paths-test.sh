#!/usr/bin/env bash
# Tests that every outside path in tools/tests/outside-reads.txt still selects the tools suite on its own. With *
# rows in the table everything selects tools, so this runs tools/affected.sh in a copy of the repo's check.sh,
# affected.sh, affected-reads.sh, pubspecs and table, with each * turned into "-" and a stub for every script that has a row.
# (affected-test.sh covers the real table as it stands.)
#
#   bash tools/tests/affected-paths-test.sh
#
# Prints PASS <case> / FAIL <case> and exits 1 if any case failed.
set -u

cd "$(dirname "$0")/../.." || exit 2
real="$(pwd)"
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/affected-paths-XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT

fails=0
cases=0
# expect <case> <want> <got>: passes when the output is exactly <want>.
expect() {
  cases=$((cases + 1))
  if [ "$2" = "$3" ]; then
    echo "PASS $1"
  else
    echo "FAIL $1"
    fails=$((fails + 1))
    printf '    want: [%s]\n    got:  [%s]\n' "$2" "$3"
  fi
}

stripped="$tmp/stripped"
mkdir -p "$stripped/tools/tests" || exit 2
cp "$real/tools/check.sh" "$real/tools/affected.sh" "$real/tools/affected-reads.sh" "$stripped/tools/"
while IFS= read -r f; do
  mkdir -p "$stripped/$(dirname "$f")" && cp "$real/$f" "$stripped/$f"
done < <(git -C "$real" ls-files -- '*pubspec.yaml')
awk -F'|' 'BEGIN { OFS = "|" } $0 !~ /^[[:space:]]*(#|$)/ { n = split($2, w, " "); o = " "
  for (i = 1; i <= n; i++) o = o (w[i] == "*" || w[i] == "!" ? "-" : w[i]) " "; $2 = o } { print }' \
  "$real/tools/tests/outside-reads.txt" > "$stripped/tools/tests/outside-reads.txt"
table_paths=""
while IFS='|' read -r s paths _; do
  s="${s//[[:space:]]/}"
  case "$s" in '' | \#*) continue ;; esac
  echo "exit 0" > "$stripped/tools/tests/$s"
  read -ra list <<< "${paths//$'\r'/}"
  for p in ${list[@]+"${list[@]}"}; do [ "$p" = - ] || table_paths+="$p"$'\n'; done
done < "$stripped/tools/tests/outside-reads.txt"
stripped_deps="$(cd "$stripped" && bash tools/affected.sh --deps tools 2>/dev/null)"
expect "the copy without * rows does not key the whole repo" "tools" "$(head -n 1 <<< "$stripped_deps")"

mapfile -t tried < <(printf '%s' "$table_paths" | LC_ALL=C sort -u)
# try_path <index>: writes what a change to a file matching tried[index] does; six run at once, for the time limit.
try_path() {
  local p="${tried[$1]}" file got="no file matches"
  file="$(git -C "$real" ls-files -- "$p" "$p/*" | head -n 1)"
  if [ -n "$file" ]; then
    got="selects=$(cd "$stripped" && bash tools/affected.sh "$file" 2>/dev/null | grep -cx tools)"
    got+=" deps=$(grep -cxF -- "$p" <<< "$stripped_deps")"
  fi
  echo "$got" > "$tmp/try-$1"
}
for ((k = 0; k < ${#tried[@]}; k++)); do
  try_path "$k" &
  if [ $((k % 6)) = 5 ]; then wait; fi
done
wait
for ((k = 0; k < ${#tried[@]}; k++)); do
  expect "changing ${tried[k]} selects tools" "selects=1 deps=1" "$(cat "$tmp/try-$k" 2>/dev/null)"
done
expect "the table lists outside paths to try" 1 "$([ "${#tried[@]}" -gt 0 ] && echo 1 || echo 0)"

echo "$cases cases, $fails failed"
[ "$fails" -eq 0 ]
