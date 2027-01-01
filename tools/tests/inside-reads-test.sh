#!/usr/bin/env bash
# Tests what a tools test script's own key covers inside tools/ (tools/affected-reads.sh, which reads
# tools/tests/inside-reads.txt): the paths of its row, or all of tools/ when there is no plain row. Then it holds the
# real table to the scripts: a file that a script with a row, or a file of its row, names and the row leaves out would
# be a change that reruns nothing, so it fails here.
#
#   bash tools/tests/inside-reads-test.sh
#
# Prints PASS <case> / FAIL <case>; exits 1 on a failure.
set -u

cd "$(dirname "$0")/../.." || exit 2
real="$(pwd)"
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/inside-reads-XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT

fails=0
cases=0
expect() { # expect <case> <want> <got>
  cases=$((cases + 1))
  if [ "$2" = "$3" ]; then
    echo "PASS $1"
  else
    echo "FAIL $1"
    fails=$((fails + 1))
    printf '    want: [%s]\n    got:  [%s]\n' "$2" "$3"
  fi
}

repo="$tmp/repo"
mkdir -p "$repo/tools/tests/fixtures/set" || exit 2
inside="$repo/tools/tests/inside-reads.txt"
printf 'a-test.sh | docs/a.md | a\nb-test.sh | - | b\ns-test.sh | * docs/a.md | s\ng-test.sh | ! | g\n' \
  > "$repo/tools/tests/outside-reads.txt"
# folders <script>: what the script's key covers, as tools/affected.sh --script-reads prints it, without the name.
folders() {
  (cd "$repo" && . "$real/tools/affected-reads.sh" && print_script_reads "$1" | sed "s/^$1 //")
}
# The files of every row's key: the script itself, and what runs and remembers it.
always="tools/selftest.sh tools/selftest-remember.sh tools/affected-reads.sh"

for f in a.sh b.sh one.sh two.sh check.sh affected.sh tests/a-lib.sh; do echo "true" > "$repo/tools/$f"; done

expect "with no table a script reads all of tools/" "tools docs/a.md" "$(folders a-test.sh)"
cat > "$inside" << 'EOF'
# a comment
@pair | tools/one.sh tools/two.sh | two that go together
a-test.sh | tools/a.sh tools/tests/a-lib.sh | its tool
b-test.sh | tools/b.sh @pair | its tool and the pair
s-test.sh | tools/a.sh | a whole-repo script
g-test.sh | tools/a.sh | a git-state script
n-test.sh | tools/a.sh | no outside row
EOF
expect "a row replaces tools/ by its paths, the script and what runs it" \
  "tools/tests/a-test.sh $always tools/a.sh tools/tests/a-lib.sh docs/a.md" "$(folders a-test.sh)"
expect "a set's name stands for its paths" \
  "tools/tests/b-test.sh $always tools/b.sh tools/one.sh tools/two.sh" "$(folders b-test.sh)"
expect "a row does not narrow a * script" "." "$(folders s-test.sh)"
expect "a row does not narrow a script with no outside row" "." "$(folders n-test.sh)"
expect "a row does not give a ! script a key" "!" "$(folders g-test.sh)"
echo 'a-test.sh | tools/a.sh | its tool' > "$inside"
expect "a script with no row reads all of tools/" "tools" "$(folders b-test.sh)"
echo 'a-test.sh | tools/a.sh * | its tool' > "$inside"
expect "a * in the row is all of tools/" "tools docs/a.md" "$(folders a-test.sh)"
echo 'a-test.sh | | its tool' > "$inside"
expect "an empty paths field is all of tools/" "tools docs/a.md" "$(folders a-test.sh)"
echo 'a-test.sh | tools/a.sh @nosuch | its tool' > "$inside"
expect "a set nobody made is all of tools/" "tools docs/a.md" "$(folders a-test.sh)"
echo 'a-test.sh | tools/a.sh tools/oen.sh | its tool' > "$inside"
expect "a path with a typing mistake is all of tools/" "tools docs/a.md" "$(folders a-test.sh)"
printf '@pair | tools/one.sh tools/two.sh | two\na-test.sh | tools/a.sh @pair | its tool\n' > "$inside"
mv "$repo/tools/two.sh" "$repo/tools/zwei.sh"
expect "a file renamed under its row, here in a set, is all of tools/" "tools docs/a.md" "$(folders a-test.sh)"
mv "$repo/tools/zwei.sh" "$repo/tools/two.sh"

# gaps <root>: one line per fault of the root's inside-reads.txt: a row with no script, twice or with no reason, a path
# that is a pattern or is not there, and a file that the script or a file of its row names but the row does not cover.
# A name is a file's name without its folder, anywhere in a line that is no comment. The check files, which every key
# holds, and affected.sh name nearly all of tools/, but a script with a row runs them only in a copy of its own, which
# holds what the script put there; so what they name is not followed, nor what a .txt or a file under fixtures/ names.
# For fixtures/<folder>, the folder counts as named; for tools/part-$x.sh, every file that begins like that. A name put
# together in another way, or a folder's whole list, no search can see: such a script gets no row.
# Also a fault: a file that every key holds (but check.sh) names a new part of its own, which then is in no key.
gaps() {
  (cd "$1" && {
    find tools -type f | sed 's/^/F /'
    sed 's/\r$//; s/^/T /' tools/tests/inside-reads.txt
    find tools -type f \( -name '*.sh' -o -name '*.py' -o -name '*.awk' -o -name '*.dart' -o -name pre-push \) \
      ! -path '*/fixtures/*' -exec grep -HoE \
      '^[[:space:]]*#.*|(tests/)?fixtures/[A-Za-z0-9_-]+|[A-Za-z0-9_./-]*tools/[A-Za-z0-9_./-]*\$[{]?[A-Za-z_]+}?[.](sh|py|awk|dart)|[A-Za-z0-9_.-]+' {} + |
      grep -vE '^[^:]*:[[:space:]]*#' | LC_ALL=C sort -u | sed 's/^/W /'
  } | awk -f "$real/tools/tests/inside-gaps.awk" | LC_ALL=C sort -u)
}

echo ". tools/one.sh # its part" > "$repo/tools/two.sh"
echo "bash tools/b.sh" > "$repo/tools/check.sh"
printf '# not a read: two.sh\nbash tools/a.sh && bash tools/check.sh\n' > "$repo/tools/tests/a-test.sh"
echo "x" > "$repo/tools/tests/fixtures/set/x.txt"
echo 'a-test.sh | tools/a.sh | its tool' > "$inside"
expect "a row that covers what its script names has no gap; a comment and a check file's names do not count" "" "$(gaps "$repo")"
echo 'for f in b.sh; do cp "$real/tools/$f" x; done' >> "$repo/tools/tests/a-test.sh"
expect "a file the script names and the row leaves out is a gap" \
  "a-test.sh: tools/tests/a-test.sh names tools/b.sh" "$(gaps "$repo")"
echo 'a-test.sh | tools/a.sh tools/b.sh tools/two.sh | its tool' > "$inside"
expect "so is one that a file of the row names" "a-test.sh: tools/two.sh names tools/one.sh" "$(gaps "$repo")"
echo 'fix=tools/tests/fixtures/set' >> "$repo/tools/tests/a-test.sh"
printf '@pair | tools/one.sh tools/two.sh | two\na-test.sh | tools/a.sh tools/b.sh @pair | its tool\n' > "$inside"
expect "and a fixture folder" "a-test.sh: tools/tests/a-test.sh names tools/tests/fixtures/set" "$(gaps "$repo")"
printf 'a-test.sh | tools/a.sh tools/b.sh tools/tests/fixtures | its tool\n' > "$inside"
expect "a folder in the row covers what lies under it" "" "$(gaps "$repo")"
echo 'for f in one; do . tools/part-$f.sh; done' > "$repo/tools/a.sh"
echo "true" > "$repo/tools/part-one.sh"
expect "a name put together from a part and a variable names every file that begins like that" \
  "a-test.sh: tools/a.sh names tools/part-one.sh" "$(gaps "$repo")"
echo "true" > "$repo/tools/a.sh"
printf 'a-test.sh | tools/a.sh tools/b.sh tools/tests/fixtures tools/gone.sh tools/*.sh @no |\nz-test.sh | tools/a.sh | z\n' > "$inside"
expect "a missing file, a pattern, a set nobody made, no reason and no script are faults" \
  "a-test.sh has no reason
a-test.sh: @no is no plain path
a-test.sh: tools/*.sh is no plain path
a-test.sh: tools/gone.sh is not there
z-test.sh is no script" "$(gaps "$repo")"
echo 'a-test.sh | tools/a.sh tools/b.sh tools/tests/fixtures | its tool' > "$inside"
printf '# spoken of: two.sh\nbash tools/affected.sh a-test.sh runner.txt\n. tools/one.sh\n' > "$repo/tools/selftest.sh"
expect "a part of a file that every key holds, which no key holds itself, is a fault" \
  "tools/selftest.sh names tools/one.sh, which no key holds" "$(gaps "$repo")"

expect "the real table covers what its scripts name" "" "$(gaps "$real")"

if [ "$fails" -gt 0 ]; then
  echo "RESULT: $fails of $cases case(s) failed"
  exit 1
fi
echo "RESULT: ok: $cases case(s) passed"
exit 0
