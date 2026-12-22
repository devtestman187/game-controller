#!/usr/bin/env bash
# Tests newgame/tools/build-ios-pack.sh --check: the iPhone pack in controller_app/ must be the one made from
# the newgame/ sources now in the tree. First the repository itself, then small made-up repositories with a fake
# pack: all right, CRLF checkout, missing in the pack, changed, added, removed, pack replaced, no list file.
#
#   bash tools/tests/ios-pack-test.sh
set -u
cd "$(dirname "$0")/../.." || exit 2
script="$PWD/newgame/tools/build-ios-pack.sh"
# A git hook's variables would point the made-up repositories at this one.
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/thumbparty-iospack-XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT
failed=0

# expect <case> <repository> <exit code> <output>
expect() {
  local got rc
  got="$(bash "$script" --check "$2" 2>&1)"
  rc=$?
  if [ "$rc" = "$3" ] && [ "$got" = "$4" ]; then
    echo "PASS $1"
  else
    echo "FAIL $1: want exit $3 '${4//$'\n'/ | }', got exit $rc '${got//$'\n'/ | }'"
    failed=1
  fi
}

# fake_pack <file> <name>...: a Godot pack (format 3) that holds only a directory of these names.
fake_pack() {
  perl -e '
    my $out = shift;
    open my $f, ">:raw", $out or die;
    print $f "GDPC", pack("V5 Q< Q< V16", 3, 4, 8, 0, 2, 104, 104, (0) x 16);
    print $f pack("V", scalar @ARGV);
    for my $n (@ARGV) {
      my $p = $n . "\0" x (4 - length($n) % 4);
      print $f pack("V", length $p), $p, pack("Q< Q< x16 V", 0, 0, 0);
    }
  ' "$@"
}

sha_of() { if command -v sha256sum >/dev/null 2>&1; then sha256sum; else shasum -a 256; fi <"$1" | cut -d' ' -f1; }

names=(project.binary scripts/a.gd.remap scripts/a.gdc scenes/s.tscn.remap data/d.json)
# The git blob ids of the texts written below, from: printf '<text>\n' | git hash-object --stdin
one=5626abf0f72e58d7a153368ba57db4c673c0e171    # "one"
two=f719efd430d52bcfc8566a43b2eb655688d38871    # "two"
three=2bdf67abb163a4ffb2d7f3f0880c9fe5068ce782  # "three"
four=8510665149157c2bc901848c3e0b746954e9cbd9   # "four"
five=54f9d6da5c91d556e6b54340b1327573073030af   # "five"

# fake <name> <line end>: a repository whose pack and list are right; prints its folder.
fake() {
  local d="$tmp/$1" g="$tmp/$1/newgame"
  mkdir -p "$g/scripts" "$g/scenes" "$g/data" "$g/tests" "$g/tools" "$g/docs" "$d/controller_app/ios/GodotMap"
  git init -q "$d"
  printf '* text=auto\n' >"$d/.gitattributes"
  printf "one$2" >"$g/project.godot"
  printf "two$2" >"$g/export_presets.cfg"
  printf "three$2" >"$g/scripts/a.gd"
  printf "four$2" >"$g/scenes/s.tscn"
  printf "five$2" >"$g/data/d.json"
  # None of these go into a pack.
  printf 'x\n' >"$g/tests/test_a.gd"
  printf 'x\n' >"$g/tools/t.sh"
  printf 'x\n' >"$g/docs/read.md"
  printf 'x\n' >"$g/scripts/a.gd.uid"
  printf 'x\n' >"$g/.gitignore"
  git -C "$d" add . >/dev/null 2>&1
  fake_pack "$d/controller_app/ios/GodotMap/Runner.pck" "${names[@]}"
  {
    echo "pack $(sha_of "$d/controller_app/ios/GodotMap/Runner.pck")"
    echo "$five data/d.json"
    echo "$two export_presets.cfg"
    echo "$one project.godot"
    echo "$four scenes/s.tscn"
    echo "$three scripts/a.gd"
  } >"$g/tools/ios-pack-sources.txt"
  echo "$d"
}

ok="ok ios pack: 5 source files match"

out="$(bash "$script" --check 2>&1)"
rc=$?
if [ "$rc" = 0 ]; then
  echo "PASS the repository's pack matches newgame/"
else
  echo "FAIL the repository's pack matches newgame/: exit $rc"
  printf '%s\n' "$out" | sed 's/^FAIL/FAIL  /'
  failed=1
fi

d="$(fake right '\n')"
expect "all right" "$d" 0 "$ok"

d="$(fake crlf '\r\n')"
sed 's/$/\r/' "$d/newgame/tools/ios-pack-sources.txt" >"$tmp/list" && cp "$tmp/list" "$d/newgame/tools/ios-pack-sources.txt"
expect "a CRLF checkout gives the same answer" "$d" 0 "$ok"

d="$(fake missing '\n')"
fake_pack "$d/controller_app/ios/GodotMap/Runner.pck" project.binary scripts/a.gdc data/d.json
sed "s/^pack .*/pack $(sha_of "$d/controller_app/ios/GodotMap/Runner.pck")/" "$d/newgame/tools/ios-pack-sources.txt" \
  >"$tmp/list" && cp "$tmp/list" "$d/newgame/tools/ios-pack-sources.txt"
expect "files missing from the pack are named" "$d" 1 "FAIL ios pack: missing from the pack: scenes/s.tscn
FAIL ios pack: missing from the pack: scripts/a.gd"

d="$(fake changed '\n')"
printf 'three # more\n' >"$d/newgame/scripts/a.gd"
expect "a changed script is named" "$d" 1 "FAIL ios pack: changed since the pack was made: scripts/a.gd"

d="$(fake settings '\n')"
printf 'other\n' >"$d/newgame/export_presets.cfg"
expect "changed export settings are named" "$d" 1 "FAIL ios pack: changed since the pack was made: export_presets.cfg"

d="$(fake added '\n')"
printf 'x\n' >"$d/newgame/data/new.json"
git -C "$d" add newgame/data/new.json >/dev/null 2>&1
expect "an added file is named" "$d" 1 "FAIL ios pack: missing from the pack: data/new.json
FAIL ios pack: added since the pack was made: data/new.json"

d="$(fake removed '\n')"
git -C "$d" rm -q -f newgame/data/d.json
expect "a removed file is named" "$d" 1 "FAIL ios pack: removed since the pack was made: data/d.json"

d="$(fake replaced '\n')"
fake_pack "$d/controller_app/ios/GodotMap/Runner.pck" "${names[@]}" extra
expect "a pack replaced by hand fails" "$d" 1 "FAIL ios pack: the pack is not the one the list was made for"

d="$(fake nolist '\n')"
rm "$d/newgame/tools/ios-pack-sources.txt"
expect "no list file fails" "$d" 1 "FAIL ios pack: no list file newgame/tools/ios-pack-sources.txt"

d="$(fake nopack '\n')"
printf 'not a pack' >"$d/controller_app/ios/GodotMap/Runner.pck"
expect "a file that is no pack fails" "$d" 1 "FAIL ios pack: the pack cannot be read"

exit $failed
