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

# gaps <root>: one line per fault of the root's inside-reads.txt: a row with no script, twice or with no reason, a path
# that is a pattern or is not there, and a file that the script or a file of its row names but the row does not cover.
# A name is a file's name without its folder, anywhere in a line that is no comment. The check files, which every key
# holds, and affected.sh name nearly all of tools/, but a script with a row runs them only in a copy of its own, which
# holds what the script put there; so what they name is not followed, nor what a .txt or a file under fixtures/ names.
# For fixtures/<folder>, the folder counts as named; for tools/part-$x.sh, every file that begins like that. A name put
# together in another way, or a folder's whole list, no search can see: such a script gets no row.
gaps() {
  (cd "$1" && {
    find tools -type f | sed 's/^/F /'
    sed 's/\r$//; s/^/T /' tools/tests/inside-reads.txt
    find tools -type f \( -name '*.sh' -o -name '*.py' -o -name '*.awk' -o -name '*.dart' -o -name pre-push \) \
      ! -path '*/fixtures/*' -exec grep -HoE \
      '^[[:space:]]*#.*|(tests/)?fixtures/[A-Za-z0-9_-]+|[A-Za-z0-9_./-]*tools/[A-Za-z0-9_./-]*\$[{]?[A-Za-z_]+}?[.](sh|py|awk|dart)|[A-Za-z0-9_.-]+' {} + |
      grep -vE '^[^:]*:[[:space:]]*#' | LC_ALL=C sort -u | sed 's/^/W /'
  } | awk '
    function covered(path, row,   n, i, p) {
      if (path in always) return 1
      n = split(row, p, " ")
      for (i = 1; i <= n; i++) if (path == p[i] || index(path, p[i] "/") == 1) return 1
      return 0
    }
    BEGIN {
      n = split("check.sh check-par.sh check-cache.sh check-memory.sh selftest.sh selftest-remember.sh affected-reads.sh", a, " ")
      for (i = 1; i <= n; i++) always["tools/" a[i]] = ends["tools/" a[i]] = 1
      ends["tools/affected.sh"] = 1
    }
    /^F / {
      path = substr($0, 3)
      files[path] = 1
      for (dir = path; sub("/[^/]*$", "", dir); ) dirs[dir] = 1
      if (path ~ /\/fixtures\/|\/README|\/\.gitignore$/) next # names that many folders have
      base = path; sub(".*/", "", base)
      where[base] = where[base] " " path
      next
    }
    /^T / {
      line = substr($0, 3)
      if (line ~ /^[[:space:]]*(#|$)/) next
      split(line, field, "|")
      name = field[1]; gsub(/[[:space:]]/, "", name)
      if (field[3] ~ /^[[:space:]]*$/) print name " has no reason"
      if (name in row) print name " has two rows"
      row[name] = field[2]
      order[++rows] = name
      next
    }
    /^W / {
      line = substr($0, 3)
      at = index(line, ":")
      path = substr(line, 1, at - 1); word = substr(line, at + 1)
      if (word ~ /[$]/) { # tools/part-$x.sh names every file that begins like that
        sub(/.*tools\//, "tools/", word); sub(/[$].*/, "", word)
        begins[path] = begins[path] " " word
      } else if (word ~ /fixtures\//) {
        sub(/^tests\//, "", word)
        if (("tools/tests/" word) in dirs) names[path] = names[path] " tools/tests/" word
      } else if (word in where) names[path] = names[path] where[word]
    }
    END {
      if (!rows) print "no rows"
      for (path in begins) {
        n = split(begins[path], p, " ")
        for (i = 1; i <= n; i++) for (f in files) if (index(f, p[i]) == 1) names[path] = names[path] " " f
      }
      for (r = 1; r <= rows; r++) {
        name = order[r]; text = ""
        n = split(row[name], p, " ")
        for (i = 1; i <= n; i++) {
          if (p[i] ~ /^@/ && p[i] in row && name !~ /^@/) text = text " " row[p[i]]
          else if (p[i] ~ /[*?[!@]/) print name ": " p[i] " is no plain path"
          else { text = text " " p[i]; if (!(p[i] in files) && !(p[i] in dirs)) print name ": " p[i] " is not there" }
        }
        if (name ~ /^@/) continue
        script = "tools/tests/" name
        if (!(script in files)) { print name " is no script"; continue }
        for (path in names) {
          if (path != script && (path in ends || !covered(path, text))) continue
          n = split(names[path], p, " ")
          for (i = 1; i <= n; i++)
            if (p[i] != script && !covered(p[i], text)) print name ": " path " names " p[i]
        }
      }
    }' | LC_ALL=C sort -u)
}

for f in a.sh b.sh one.sh two.sh check.sh affected.sh; do echo "true" > "$repo/tools/$f"; done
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

expect "the real table covers what its scripts name" "" "$(gaps "$real")"

if [ "$fails" -gt 0 ]; then
  echo "RESULT: $fails of $cases case(s) failed"
  exit 1
fi
echo "RESULT: ok: $cases case(s) passed"
exit 0
