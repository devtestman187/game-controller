#!/usr/bin/env bash
# Tests that every remembered key holds the tool versions (tools/check-cache.sh): another Flutter, Dart or git version,
# or another Godot program, gives another key; a tool that cannot be read counts as "unknown".
#
#   bash tools/tests/check-cache-versions-test.sh
#
# The copy is a temp git repo with check-cache.sh, a stand-in Flutter SDK (its two version files) and a git wrapper
# that can report another version. Each key is taken by a new bash, as a new check would.
set -u

cd "$(dirname "$0")/../.." || exit 2
src="$(pwd)"
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/check-versions-XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT
repo="$tmp/repo"
sdk="$tmp/sdk"
mkdir -p "$repo/tools" "$sdk/bin/cache/dart-sdk" "$tmp/bin" || exit 2
cp "$src/tools/check-cache.sh" "$src/tools/check-memory.sh" "$repo/tools/" || exit 2
git init -q "$repo"
git -C "$repo" add tools 2> /dev/null

flutter_version() { echo "{\"flutterVersion\": \"$1\"}" > "$sdk/bin/cache/flutter.version.json"; }
dart_version() { echo "$1" > "$sdk/bin/cache/dart-sdk/version"; }
flutter_version 1.0.0
dart_version 2.0.0
printf '#!/usr/bin/env bash\n' > "$sdk/bin/flutter"
real_git="$(command -v git)"
cat > "$tmp/bin/git" << EOF
#!/usr/bin/env bash
if [ "\${1:-}" = --version ] && [ -n "\${FAKE_GIT_VERSION:-}" ]; then echo "git version \$FAKE_GIT_VERSION"; exit 0; fi
exec "$real_git" "\$@"
EOF
chmod +x "$sdk/bin/flutter" "$tmp/bin/git"
unset GODOT CHECK_FLUTTER FAKE_GIT_VERSION CHECK_TEST_CONCURRENCY

# keys [NAME=value ...]: the two keys of the copy, "<suite key> <script key>": suite_key's and content_key's.
keys() {
  (cd "$repo" && env PATH="$tmp/bin:$PATH" CHECK_FLUTTER="$sdk/bin/flutter" "$@" bash -c '
    root="$PWD"
    . tools/check-cache.sh
    suite_key runner
    a="$cache_key"
    content_key tools
    echo "$a $cache_key"')
}

fails=0
cases=0
report() { # report <case> <0 passed | 1 failed>
  cases=$((cases + 1))
  if [ "$2" = 0 ]; then
    echo "PASS $1"
  else
    echo "FAIL $1"
    fails=$((fails + 1))
    printf '    | before: %s\n    | now:    %s\n' "$base" "$now"
  fi
}
# differs <case> [NAME=value ...]: both keys differ from the first ones.
differs() {
  local name="$1" r=1
  shift
  now="$(keys "$@")"
  [ -n "${now% *}" ] && [ -n "${now#* }" ] && [ "${now% *}" != "${base% *}" ] && [ "${now#* }" != "${base#* }" ] && r=0
  report "$name" "$r"
}

base="$(keys)"
now="$(keys)"
if [ -n "${base#* }" ] && [ "$now" = "$base" ]; then r=0; else r=1; fi
report "the same tools give the same keys" "$r"

flutter_version 1.0.1
differs "another Flutter version gives other keys"
flutter_version 1.0.0
dart_version 2.0.1
differs "another Dart version gives other keys"
dart_version 2.0.0
differs "another git version gives other keys" FAKE_GIT_VERSION=0.0.1
differs "a Godot program gives other keys" GODOT=/x/godot_4_console
godot="$now"
now="$(keys GODOT=/x/godot_5_console)"
if [ "${now% *}" != "${godot% *}" ] && [ "${now#* }" != "${godot#* }" ]; then r=0; else r=1; fi
report "another Godot file name gives other keys" "$r"
now="$(keys GODOT=/y/godot_4_console)"
if [ "$now" = "$godot" ]; then r=0; else r=1; fi
report "the folder of the Godot program does not count" "$r"
printf 'abc' > "$tmp/godot_4_console"
godot="$(keys GODOT="$tmp/godot_4_console")"
printf 'abcd' > "$tmp/godot_4_console"
now="$(keys GODOT="$tmp/godot_4_console")"
if [ "${now% *}" != "${godot% *}" ] && [ "${now#* }" != "${godot#* }" ]; then r=0; else r=1; fi
report "a Godot program of another size gives other keys" "$r"
differs "another system gives other keys" OSTYPE=another-system
differs "a set test concurrency gives other keys" CHECK_TEST_CONCURRENCY=2

rm -f "$sdk/bin/cache/flutter.version.json" "$sdk/bin/cache/dart-sdk/version"
differs "version files that cannot be read still give keys, others than before"
line="$(cd "$repo" && CHECK_FLUTTER="$sdk/bin/flutter" bash -c 'root="$PWD"; . tools/check-cache.sh; version_line
  echo "$cache_versions"')"
case "$line" in *"flutter=unknown dart=unknown "*"bash=$BASH_VERSION"*) r=0 ;; *) r=1 ;; esac
now="$line"
report "they are named unknown, and bash is named" "$r"

if [ "$fails" -gt 0 ]; then
  echo "RESULT: $fails of $cases case(s) failed"
  exit 1
fi
echo "RESULT: ok: $cases case(s) passed"
exit 0
