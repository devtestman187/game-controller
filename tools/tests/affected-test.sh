#!/usr/bin/env bash
# Tests tools/affected.sh: which check.sh suites a change touches, the --not complement
# for CHECK_SKIP, the --deps folders and the exit codes. The fake repo has a check.sh
# --list table and four packages: a -> b -> c (path deps), and d alone (its `path:`
# key is the hosted path package, not a dependency). The last cases run the real script
# on the real repo, where a protocol change reaches every package and app.
#
#   bash tools/tests/affected-test.sh
#
# Prints PASS <case> / FAIL <case> and exits 1 if any case failed.
set -u

cd "$(dirname "$0")/../.." || exit 2
real="$(pwd)"
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/affected-XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT
repo="$tmp/repo"
mkdir -p "$repo/tools" || exit 2
for script in affected.sh affected-reads.sh; do
  if [ -f "$real/tools/$script" ]; then cp "$real/tools/$script" "$repo/tools/$script"; fi
done
# An empty outside-reads table and no tools scripts: the fake tools suite reads nothing outside tools/.
mkdir -p "$repo/tools/tests" && : > "$repo/tools/tests/outside-reads.txt"

fails=0
cases=0
pass() { echo "PASS $1"; }
fail() { echo "FAIL $1"; fails=$((fails + 1)); }

# expect <case> <want> <got>: passes when the output (or exit code) is exactly <want>.
expect() {
  cases=$((cases + 1))
  if [ "$2" = "$3" ]; then
    pass "$1"
  else
    fail "$1"
    printf '    want: [%s]\n    got:  [%s]\n' "$2" "$3"
  fi
}

# run <args...>: the script in the fake repo; stdout only.
run() { (cd "$repo" && bash tools/affected.sh "$@" 2>/dev/null); }

# real_run <args...>: the script in the real repo; stdout only.
real_run() { (cd "$real" && bash tools/affected.sh "$@" 2>/dev/null); }

# The fake check.sh answers only --list, with the real table's columns.
cat > "$repo/tools/check.sh" <<'EOF'
#!/usr/bin/env bash
if [ "${1:-}" = --list ]; then
  cat <<'TABLE'
format      .               code formatting
analyze     .               static analysis
a           packages/a      package a
b           packages/b      package b
c           packages/c      package c
d           packages/d      package d
tools       .               shell tool self-tests
TABLE
  exit 0
fi
exit 2
EOF

mkdir -p "$repo/packages/a/lib" "$repo/packages/a/test" "$repo/packages/b/lib" "$repo/packages/c/lib" \
  "$repo/packages/d/lib" "$repo/docs/briefs" "$repo/assets/sounds" || exit 2
printf 'name: a\ndependencies:\n  b:\n    path: ../b\n' > "$repo/packages/a/pubspec.yaml"
printf 'name: b\ndependencies:\n  c:\n    path: ../c\n' > "$repo/packages/b/pubspec.yaml"
printf 'name: c\n' > "$repo/packages/c/pubspec.yaml"
printf 'name: d\ndependencies:\n  path: ^1.9.1\n' > "$repo/packages/d/pubspec.yaml"
for p in a b c d; do echo "void main() {}" > "$repo/packages/$p/lib/x.dart"; done
echo "void main() {}" > "$repo/packages/a/test/z_test.dart"
echo "# notes" > "$repo/docs/briefs/x.md"
echo "# readme" > "$repo/README.md"
echo "wav" > "$repo/assets/sounds/x.wav"
echo "# options" > "$repo/analysis_options.yaml"
echo "# lock" > "$repo/pubspec.lock"

# Explicit paths: the suites a change touches, in check.sh order, never format or analyze.
expect "c changes reach a, b and c" "$(printf 'a\nb\nc')" "$(run packages/c/lib/x.dart)"
expect "b changes reach a and b" "$(printf 'a\nb')" "$(run packages/b/lib/x.dart)"
expect "a alone reaches only a" "a" "$(run packages/a/test/z_test.dart)"
expect "d alone reaches only d" "d" "$(run packages/d/lib/x.dart)"
expect "tools/ maps to the tools suite" "tools" "$(run tools/tests/foo-test.sh)"
expect "a leading ./ is dropped" "a" "$(run ./packages/a/test/z_test.dart)"
expect "two paths give the union" "$(printf 'a\nd')" "$(run packages/d/lib/x.dart packages/a/test/z_test.dart)"
expect "a package pubspec.yaml gives every suite" "$(printf 'a\nb\nc\nd\ntools')" "$(run packages/c/pubspec.yaml)"
expect "tools/check.sh gives every suite" "$(printf 'a\nb\nc\nd\ntools')" "$(run tools/check.sh)"
expect "tools/affected.sh gives every suite" "$(printf 'a\nb\nc\nd\ntools')" "$(run tools/affected.sh)"
expect "analysis_options.yaml gives every suite" "$(printf 'a\nb\nc\nd\ntools')" "$(run analysis_options.yaml)"
expect "root pubspec.lock gives every suite" "$(printf 'a\nb\nc\nd\ntools')" "$(run pubspec.lock)"
expect "an unmapped fixture file gives every suite" "$(printf 'a\nb\nc\nd\ntools')" "$(run fixtures/x.wav)"
expect "an unmapped root file gives every suite" "$(printf 'a\nb\nc\nd\ntools')" "$(run ci.yaml)"
expect "docs/ gives no suite" "" "$(run docs/briefs/x.md)"
expect "a top-level .md gives no suite" "" "$(run README.md)"

# --not: the complement as one line, for CHECK_SKIP.
expect "--not gives the other suites on one line" "d tools" "$(run --not packages/c/lib/x.dart)"
expect "--not with docs skips nothing selected" "a b c d tools" "$(run --not docs/briefs/x.md)"

# --deps: the suite's folder and every package folder it depends on, transitively.
expect "--deps a lists a, b and c" "$(printf 'packages/a\npackages/b\npackages/c')" "$(run --deps a)"
expect "--deps b lists b and c" "$(printf 'packages/b\npackages/c')" "$(run --deps b)"
expect "--deps d lists only d" "packages/d" "$(run --deps d)"
expect "--deps tools lists tools" "tools" "$(run --deps tools)"

# --deps-all: every suite's --deps folders in one pass, as "<suite> <folder>" lines in check.sh order.
all_want="$(printf 'a packages/a\na packages/b\na packages/c\nb packages/b\nb packages/c\nc packages/c\nd packages/d\ntools tools')"
expect "--deps-all lists every suite's folders as suite and folder lines" "$all_want" "$(run --deps-all)"
all_same=1
for s in a b c d tools; do
  [ "$(run --deps-all | awk -v s="$s" '$1 == s { print $2 }')" = "$(run --deps "$s")" ] || all_same=0
done
expect "--deps-all gives each suite the folders --deps gives it" 1 "$all_same"
run --deps-all packages/b >/dev/null; expect "--deps-all with paths exits 2" 2 "$?"
run --deps-all --not >/dev/null; expect "--deps-all with --not exits 2" 2 "$?"
run --deps-all --deps a >/dev/null; expect "--deps-all with --deps exits 2" 2 "$?"

# Bad input exits 2.
run --deps format >/dev/null; expect "--deps format exits 2" 2 "$?"
run --deps nosuch >/dev/null; expect "--deps with an unknown suite exits 2" 2 "$?"
run --deps >/dev/null; expect "--deps without a suite exits 2" 2 "$?"
run --deps a packages/b >/dev/null; expect "--deps with paths exits 2" 2 "$?"
run --deps a --not >/dev/null; expect "--deps with --not exits 2" 2 "$?"
run --bogus >/dev/null; expect "an unknown option exits 2" 2 "$?"

# The tools suite's outside reads (tools/tests/outside-reads.txt, "script | paths | reason"): the tools suite is
# tools/ plus the rows of its scripts (every *-test.sh outside runner-suite.txt, ios-pack-test.sh aside). A script
# with no row, a * row, an empty paths field or a missing table gives the whole repo ".".
reads="$tmp/reads"
mkdir -p "$reads/tools/tests" "$reads/packages/d" || exit 2
cp "$repo/tools/affected.sh" "$repo/tools/affected-reads.sh" "$repo/tools/check.sh" "$reads/tools/"
for s in one two three r ios-pack; do echo "exit 0" > "$reads/tools/tests/$s-test.sh"; done
echo "r-test.sh" > "$reads/tools/tests/runner-suite.txt"
table="$reads/tools/tests/outside-reads.txt"
good_table() {
  cat > "$table" <<'EOF'
# script | outside paths | reason
one-test.sh | docs/guide packages/*/lib | reads the guide and every lib
two-test.sh | fixtures/x.wav | reads one fixture
three-test.sh | - | reads nothing outside tools/
EOF
}
reads_run() { (cd "$reads" && bash tools/affected.sh "$@" 2>/dev/null); }
good_table
expect "--deps tools gives tools plus the union of the rows" \
  "$(printf 'tools\ndocs/guide\nfixtures/x.wav\npackages/*/lib')" "$(reads_run --deps tools)"
expect "--deps-all gives the tools suite the same folders" \
  "$(printf 'tools docs/guide\ntools fixtures/x.wav\ntools packages/*/lib\ntools tools')" \
  "$(reads_run --deps-all | grep '^tools ' | LC_ALL=C sort)"
expect "a listed folder selects tools" "tools" "$(reads_run docs/guide/x.md)"
expect "a listed wildcard path selects tools beside the package" "$(printf 'd\ntools')" "$(reads_run packages/d/lib/x.dart)"
expect "an unlisted docs path selects nothing" "" "$(reads_run docs/other.md)"
expect "a listed unmapped file still gives every suite" "$(printf 'a\nb\nc\nd\ntools')" "$(reads_run fixtures/x.wav)"
echo "exit 0" > "$reads/tools/tests/four-test.sh"
expect "a script with no row gives the whole repo" "." "$(reads_run --deps tools)"
expect "a script with no row: any path selects tools" "tools" "$(reads_run docs/other.md)"
expect "a script with no row: --deps-all keys tools on the whole repo" "tools ." \
  "$(reads_run --deps-all | grep '^tools ')"
rm -f "$reads/tools/tests/four-test.sh"
printf 'one-test.sh | * | cannot be pinned down\ntwo-test.sh | - | x\nthree-test.sh | - | x\n' > "$table"
expect "a * row gives the whole repo" "." "$(reads_run --deps tools)"
printf 'one-test.sh | | no paths\ntwo-test.sh | - | x\nthree-test.sh | - | x\n' > "$table"
expect "an empty paths field gives the whole repo" "." "$(reads_run --deps tools)"
printf 'one-test.sh | ! | git state\ntwo-test.sh | - | x\nthree-test.sh | - | x\n' > "$table"
expect "a ! row gives the whole repo" "." "$(reads_run --deps tools)"
expect "a ! row has no key of its own" "$(printf 'one-test.sh !\ntwo-test.sh tools')" \
  "$(reads_run --script-reads one-test.sh two-test.sh)"
rm -f "$table"
expect "a missing table gives the whole repo" "." "$(reads_run --deps tools)"
# Real rows: one reads git's worktree list, one asks git about line ends under newgame/.
expect "the real git-state and newgame/ rows" \
  "$(printf 'guard-release-route-test.sh !\nnewgame-check-test.sh .gitattributes newgame')" \
  "$(real_run --script-reads guard-release-route-test.sh newgame-check-test.sh | sed 's, tools/[^ ]*,,g')"

# No paths: git status against HEAD (renames and untracked files included).
git -C "$repo" init -q && git -C "$repo" add -A
git_commit() {
  git -C "$repo" add -A 2>/dev/null
  git -C "$repo" -c user.name=test -c user.email=test-address commit -qm "$1" 2>/dev/null
}
git_commit "fake repo"
expect "a clean tree gives no suite" "" "$(run)"
echo "// edit" >> "$repo/packages/c/lib/x.dart"
expect "a modified c file gives a, b and c" "$(printf 'a\nb\nc')" "$(run)"
git_commit "edit"
git -C "$repo" mv packages/c/lib/x.dart packages/d/lib/moved.dart 2>/dev/null
expect "a rename across packages gives both ends" "$(printf 'a\nb\nc\nd')" "$(run)"
git_commit "rename"
mkdir -p "$repo/tools/tests" && echo "exit 0" > "$repo/tools/tests/new-test.sh"
expect "an untracked tools test gives tools" "tools" "$(run)"

# The real repo: controller_app has no dependents, protocol reaches every package and app.
expect "controller_app/lib gives phone, and tools (tv-word reads it)" "$(printf 'phone\ntools')" \
  "$(real_run controller_app/lib/main.dart)"
expect "a protocol change reaches every dependent" \
  "$(printf 'protocol\nconnection\nmetrics\nkit\nlook\narena\npuzzle\nrally\nhost\nphone\ntv\ngodot\ntools')" \
  "$(real_run packages/protocol/lib/x.dart)"
expect "--deps host lists party_host, its nine package folders, then its extra reads assets and docs/briefs/m17/m17prep" \
  "$(printf 'packages/protocol\npackages/connection\npackages/metrics\npackages/game_kit\npackages/toy_look\npackages/test_game\npackages/puzzle_game\npackages/rally_game\npackages/party_host\nassets\ndocs/briefs/m17/m17prep')" \
  "$(real_run --deps host)"
expect "a real tools/affected.sh change gives every test suite" \
  "$(printf 'newgame\niospack\nwaits\nprotocol\nconnection\nmetrics\nkit\nlook\narena\npuzzle\nrally\nhost\nphone\ntv\ngodot\ntools\nrunner')" \
  "$(real_run tools/affected.sh)"
# The committed iPhone pack: its own check (iospack); no phone test reads it.
expect "a change under newgame/ selects newgame, iospack and tools (whole-repo key)" \
  "$(printf 'newgame\niospack\ntools')" "$(real_run newgame/scripts/other.gd)"
expect "a change to the iPhone pack selects iospack and tools, not phone" "$(printf 'iospack\ntools')" \
  "$(real_run controller_app/ios/GodotMap/Runner.pck)"
expect "another controller_app/ios file selects phone and tools" "$(printf 'phone\ntools')" \
  "$(real_run controller_app/ios/Podfile)"
expect "a change to ios-pack-test.sh selects iospack, tools and runner" "$(printf 'iospack\ntools\nrunner')" \
  "$(real_run tools/tests/ios-pack-test.sh)"
expect "a change to .gitattributes still selects every suite, iospack included" "$(real_run tools/affected.sh)" \
  "$(real_run .gitattributes)"
expect "--deps iospack lists newgame, the pack's folder, its test and .gitattributes" \
  "$(printf 'newgame\ncontroller_app/ios/GodotMap\ntools/tests/ios-pack-test.sh\n.gitattributes')" \
  "$(real_run --deps iospack)"
(cd "$real" && bash tools/affected.sh >/dev/null 2>&1)
expect "the real repo's own git status run exits 0" 0 "$?"

# The look suite's lint reads the board libs (extra reads, not path dependencies): --deps and
# --deps-all list them, and a change under one selects look.
expect "--deps look lists its closure, then the two lint board folders" \
  "$(printf 'packages/protocol\npackages/toy_look\npackages/party_host\npackages/rally_game')" \
  "$(real_run --deps look)"
expect "--deps-all gives look both board folders" 2 \
  "$(real_run --deps-all | grep -cE '^look packages/(party_host|rally_game)$')"
# An extra read selects look itself; the path's own package still selects its own dependents
# (rally_game: rally, host, phone, tv, godot; party_host: host, phone, tv, godot), and nothing else.
expect "a change under packages/rally_game selects look and what rally_game already selects" \
  "$(printf 'look\nrally\nhost\nphone\ntv\ngodot\ntools')" \
  "$(real_run packages/rally_game/lib/x.dart)"
expect "a change under packages/party_host selects look and what party_host already selects" \
  "$(printf 'look\nhost\nphone\ntv\ngodot\ntools')" \
  "$(real_run packages/party_host/lib/x.dart)"
# The Godot host package (godot_host) depends on party_host, and phone and tv read it (extra reads).
expect "--deps godot lists party_host's closure, then packages/godot_host" \
  "$(printf 'packages/protocol\npackages/connection\npackages/metrics\npackages/game_kit\npackages/toy_look\npackages/test_game\npackages/puzzle_game\npackages/rally_game\npackages/party_host\npackages/godot_host\nnewgame/scripts/pacer.gd\nnewgame/scripts/flags.gd\ncontroller_app/ios/Runner\ncontroller_app/ios/Runner.xcodeproj/project.pbxproj')" \
  "$(real_run --deps godot)"
expect "a change under packages/godot_host selects godot, phone and tv (phone and tv read it)" \
  "$(printf 'phone\ntv\ngodot\ntools')" \
  "$(real_run packages/godot_host/lib/godot_host.dart)"
# The godot suite's iOS tests read the new game's pacer and flags scripts and the phone app's iOS wiring.
for f in newgame/scripts/pacer.gd newgame/scripts/flags.gd controller_app/ios/Runner/AppDelegate.swift \
  controller_app/ios/Runner/PrivacyInfo.xcprivacy controller_app/ios/Runner.xcodeproj/project.pbxproj; do
  expect "a change to $f selects godot (its tests read it)" "godot" "$(real_run "$f" | grep -x godot)"
done
expect "--deps phone lists packages/godot_host as an extra read" 1 "$(real_run --deps phone | grep -cx 'packages/godot_host')"
expect "--deps tv lists packages/godot_host as an extra read" 1 "$(real_run --deps tv | grep -cx 'packages/godot_host')"

# Foreign reads: tests that read folders outside their path dependencies (host reads assets/ and
# docs/briefs/m17/m17prep; phone reads docs/briefs/m17/m17prep and site/). Each folder is an extra read.
expect "--deps host lists assets and docs/briefs/m17/m17prep as its extra reads" 2 \
  "$(real_run --deps host | grep -cE '^(assets|docs/briefs/m17/m17prep)$')"
expect "--deps phone lists docs/briefs/m17/m17prep and site as its extra reads" 2 \
  "$(real_run --deps phone | grep -cE '^(docs/briefs/m17/m17prep|site)$')"
expect "a change under site/ selects phone and tools" "$(printf 'phone\ntools')" "$(real_run site/shots/x.png)"
expect "a change under docs/briefs/m17/m17prep selects host, phone and tools" \
  "$(printf 'host\nphone\ntools')" "$(real_run docs/briefs/m17/m17prep/x.md)"
expect "a change under assets/ selects host, phone, tv and tools" "$(printf 'host\nphone\ntv\ntools')" \
  "$(real_run assets/sounds/x.wav)"
expect "--deps tv lists assets as an extra read" 1 "$(real_run --deps tv | grep -cx 'assets')"
# puzzle's tests import tools files outside its key (fuse_skill_test: tools/sim/bots.dart; puzzle_new_test and
# puzzle_start_table_test: tools/level_new.dart). tools/sim is a folder row; level_new.dart a file row.
expect "a change under tools/level_new.dart selects puzzle, tools and runner" "$(printf 'puzzle\ntools\nrunner')" "$(real_run tools/level_new.dart)"
expect "a change under tools/sim/bots.dart selects puzzle, tools and runner" "$(printf 'puzzle\ntools\nrunner')" "$(real_run tools/sim/bots.dart)"
expect "--deps puzzle lists tools/sim and tools/level_new.dart as extra reads" 2 "$(real_run --deps puzzle | grep -cxE 'tools/(sim|level_new.dart)')"
expect "--deps phone lists assets as an extra read" 1 "$(real_run --deps phone | grep -cx 'assets')"

# Drift guard: every board the lighting lint builds is a look-suite folder.
lint_boards="$(grep -oE "_Board\('[a-z_]+'" "$real/packages/toy_look/test/lighting_lints_test.dart" |
  sed -E "s/^_Board\('//; s/'$//")"
drift_ok=1
[ -n "$lint_boards" ] || drift_ok=0
for board in $lint_boards; do
  real_run --deps look | grep -qx "packages/$board" || drift_ok=0
done
expect "every _Board in the lighting lint is in --deps look" 1 "$drift_ok"

# The real tools suite: a script whose set of real-repo files is chosen while it runs (a glob, a git listing, a
# tree scan, names taken from file contents, a real dart run) keys the whole repo.
expect "a script that scans at run time keys the whole repo" "." "$(real_run --deps tools)"
star_rows="$(awk -F'|' '$0 !~ /^[[:space:]]*#/ && $2 ~ /(^| )[*]( |$)/ { gsub(/ /, "", $1); print $1 }' \
  "$real/tools/tests/outside-reads.txt" | LC_ALL=C sort)"
star_want="$(printf '%s-test.sh\n' affected affected-paths check-concurrency check-failfast check-summary \
  refusals-read refusals replay-identity1 run-wave-refusals run-wave-refusals2 run-wave-refusals3 \
  run-wave-refusals3b run-wave-refusals4 run-wave sim sync-agents tv-word | LC_ALL=C sort)"
expect "each script that scans at run time has a * row" "$star_want" "$star_rows"

# Drift guard: every tools-suite script has exactly one row, no row names a missing script, a runner-suite script's row
# is -, and every listed path matches a tracked file.
drift=""
table_rows="$(grep -vE '^[[:space:]]*(#|$)' "$real/tools/tests/outside-reads.txt" 2>/dev/null)"
[ -n "$table_rows" ] || drift="no rows;"
for f in "$real"/tools/tests/*-test.sh; do
  s="${f##*/}"
  [ "$s" = ios-pack-test.sh ] && continue
  grep -qxF "$s" "$real/tools/tests/runner-suite.txt" && continue
  count="$(awk -F' *[|] *' -v s="$s" '$1 == s' <<< "$table_rows" | wc -l | tr -d ' ')"
  [ "$count" = 1 ] || drift+=" $s has $count rows;"
done
while IFS='|' read -r s paths reason; do
  s="${s// /}"
  [ -n "$s" ] || continue
  if [ ! -f "$real/tools/tests/$s" ] || [ "$s" = ios-pack-test.sh ]; then drift+=" $s is no script of the two suites;"; fi
  if [ "${paths// /}" != - ] && grep -qxF "$s" "$real/tools/tests/runner-suite.txt"; then
    drift+=" $s reads outside tools/, which the runner suite's key does not hold;"
  fi
  [ -n "${reason// /}" ] || drift+=" $s has no reason;"
  read -ra list <<< "$paths"
  for p in ${list[@]+"${list[@]}"}; do
    case "$p" in - | '*' | '!') continue ;; esac
    [ -n "$(git -C "$real" ls-files -- "$p" "$p/*" | head -n 1)" ] || drift+=" $s: $p matches nothing;"
  done
done <<< "$table_rows"
expect "the outside-reads table matches the scripts and tracked files" "" "$drift"

echo "$cases cases, $fails failed"
[ "$fails" -eq 0 ]
