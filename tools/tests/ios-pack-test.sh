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

# Files that are in the folder but not in git would still be packed.
d="$(fake stray '\n')"
printf 'x\n' >"$d/newgame/data/stray.json"
printf 'x\n' >"$d/newgame/docs/stray.gd"
printf '*.local.json\n' >"$d/.gitignore"
printf 'x\n' >"$d/newgame/scenes/mine.local.json"
expect "files not in git that would be packed are named, ignored ones too" "$d" 1 \
  "FAIL ios pack: not in git, but would be packed: data/stray.json
FAIL ios pack: not in git, but would be packed: docs/stray.gd
FAIL ios pack: not in git, but would be packed: scenes/mine.local.json"

d="$(fake unpacked '\n')"
mkdir -p "$d/newgame/build/ios" "$d/newgame/.godot"
for f in notes.md notes.txt scripts/b.gd.uid .hidden .godot/cache build/ios/a.json tests/new.gd tools/new.sh docs/new.md; do
  printf 'x\n' >"$d/newgame/$f"
done
expect "files Godot never packs are not named" "$d" 0 "$ok"

# The export packs what is under docs/ (tried with a real export: .json, .gd and .svg files there were packed).
d="$(fake docs '\n')"
printf 'x\n' >"$d/newgame/docs/table.json"
git -C "$d" add newgame/docs/table.json >/dev/null 2>&1
expect "a file under docs/ counts as a source" "$d" 1 "FAIL ios pack: missing from the pack: docs/table.json
FAIL ios pack: added since the pack was made: docs/table.json"

d="$(fake nosources '\n')"
git -C "$d" rm -q -r -f newgame/data newgame/scripts newgame/scenes newgame/project.godot newgame/export_presets.cfg
expect "no sources: the reason reaches the screen" "$d" 1 "FAIL ios pack: no source files under newgame/"

# The export itself, with a stand-in for Godot: it writes STUB_PACK as the pack and, with STUB_EDIT, changes a
# source while it exports.
cat >"$tmp/godot" <<'EOF'
#!/usr/bin/env bash
case " $* " in
  *" --export-pack "*)
    cp "$STUB_PACK" "${@: -1}"
    if [ -n "${STUB_EDIT:-}" ]; then echo "changed during the export" >>"$STUB_EDIT"; fi
    ;;
esac
EOF
chmod +x "$tmp/godot"
fake_pack "$tmp/new.pck" "${names[@]}" extra

# export_in <repository> [file to change during the export]: sets out and rc.
export_in() {
  cp "$script" "${script%/*}/pack-lib.sh" "$1/newgame/tools/"
  out="$(GODOT="$tmp/godot" STUB_PACK="$tmp/new.pck" STUB_EDIT="${2:-}" \
    bash "$1/newgame/tools/build-ios-pack.sh" 2>&1)"
  rc=$?
}

d="$(fake export '\n')"
export_in "$d"
if [ "$rc" = 0 ] && cmp -s "$tmp/new.pck" "$d/controller_app/ios/GodotMap/Runner.pck" &&
  [ "$(bash "$script" --check "$d" 2>&1)" = "$ok" ]; then
  echo "PASS an export writes the pack and a list that matches it"
else
  echo "FAIL an export writes the pack and a list that matches it: exit $rc '${out//$'\n'/ | }'"
  failed=1
fi

d="$(fake during '\n')"
kept="$(sha_of "$d/controller_app/ios/GodotMap/Runner.pck") $(sha_of "$d/newgame/tools/ios-pack-sources.txt")"
export_in "$d" "$d/newgame/scripts/a.gd"
now="$(sha_of "$d/controller_app/ios/GodotMap/Runner.pck") $(sha_of "$d/newgame/tools/ios-pack-sources.txt")"
want="FAIL ios pack: the sources changed during the export: scripts/a.gd"
if [ "$rc" = 1 ] && [ "$out" = "$want" ] && [ "$now" = "$kept" ]; then
  echo "PASS a source changed during the export stops it, and the pack and list stay"
else
  echo "FAIL a source changed during the export: want exit 1 '$want' and the old files," \
    "got exit $rc '${out//$'\n'/ | }'"
  failed=1
fi

# A pack with the tests in it is refused, for the iPhone and for Android (before the app's build starts).
fake_pack "$tmp/new.pck" "${names[@]}" tests/test_a.gdc
d="$(fake holds '\n')"
kept="$(sha_of "$d/controller_app/ios/GodotMap/Runner.pck")"
export_in "$d"
if [ "$rc" = 1 ] && [ "$out" = "FAIL ios pack: the pack holds tests" ] &&
  [ "$(sha_of "$d/controller_app/ios/GodotMap/Runner.pck")" = "$kept" ]; then
  echo "PASS an iPhone pack that holds tests is refused, and the old one stays"
else
  echo "FAIL an iPhone pack that holds tests is refused: exit $rc '${out//$'\n'/ | }'"
  failed=1
fi
cp "${script%/*}/build-android.sh" "$d/newgame/tools/"
mkdir -p "$d/tv_test_app" "$tmp/bin"
printf '#!/usr/bin/env bash\necho "flutter $*"\nexit 1\n' >"$tmp/bin/flutter"
chmod +x "$tmp/bin/flutter"
out="$(PATH="$tmp/bin:$PATH" GODOT="$tmp/godot" STUB_PACK="$tmp/new.pck" \
  bash "$d/newgame/tools/build-android.sh" arm64-v8a 2>&1)"
rc=$?
if [ "$rc" = 1 ] && [ "$out" = "FAIL step0 apk: the pack holds tests" ]; then
  echo "PASS an Android pack that holds tests is refused before the app is built"
else
  echo "FAIL an Android pack that holds tests is refused before the app is built: exit $rc '${out//$'\n'/ | }'"
  failed=1
fi

# Both presets say what goes into a pack: they must say the same.
filters="$(tr -d '\r' <newgame/export_presets.cfg | grep -E '^(export_filter|include_filter|exclude_filter)=' | LC_ALL=C sort)"
if [ "$(wc -l <<<"$filters")" = 6 ] && [ "$(LC_ALL=C sort -u <<<"$filters" | wc -l)" = 3 ]; then
  echo "PASS the Android and the iPhone preset pack the same files"
else
  echo "FAIL the Android and the iPhone preset pack the same files: ${filters//$'\n'/ | }"
  failed=1
fi

# The Android and the iPhone preset take the same filters and encryption settings, which decide the files in a pack.
# Texture options are not compared: the two packs held the same files with different texture options (D1, Jan 1).
same="$PWD/newgame/tools/pack-same.sh"
got="$(bash "$same" 2>&1)"
rc=$?
if [ "$rc" = 0 ] && [ "$got" = "ok pack-same: the Android and iOS presets pack the same files" ]; then
  echo "PASS the Android and the iPhone preset take the same pack settings"
else
  echo "FAIL the Android and the iPhone preset take the same pack settings: exit $rc '$got'"
  failed=1
fi

# A changed include filter of the iPhone preset only, in a copy of the settings file, is named.
sed '/^name="iOS"/,/^\[preset\.1\.options\]/ s/^include_filter="/include_filter="extra\/*,/' \
  newgame/export_presets.cfg >"$tmp/changed.cfg"
got="$(bash "$same" "$tmp/changed.cfg" 2>&1)"
rc=$?
if [ "$rc" = 1 ] && [ "$got" = "FAIL pack-same: include_filter differs between the Android and iOS presets" ]; then
  echo "PASS a changed include filter in one preset is named"
else
  echo "FAIL a changed include filter in one preset is named: exit $rc '$got'"
  failed=1
fi

exit $failed
