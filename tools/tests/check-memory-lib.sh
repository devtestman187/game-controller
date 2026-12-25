# The shared setup of the check-memory tests (check-memory-test.sh, check-memory-store-test.sh): sourced, never run on
# its own. It is not named *-test.sh, so tools/selftest.sh does not run it.
#
# On top of check-cache-lib.sh (a temp git repo with stub dart and flutter): a stand-in Flutter SDK around the stubs
# (versions that can be read), newgame/ and the iospack and tools stubs, one commit and a second worktree.
# A caller gets: at, forget, is, check, versions, in_tree, and the variables repo, other, memory, sdk.
. "$(dirname "${BASH_SOURCE[0]}")/check-cache-lib.sh"

sdk="$tmp/sdk"
mkdir -p "$sdk/bin/cache/dart-sdk"
cp "$tmp/dart" "$tmp/flutter" "$tmp/stub-body.sh" "$sdk/bin/"
versions() {
  echo '{"flutterVersion": "1.0.0"}' > "$sdk/bin/cache/flutter.version.json"
  echo "2.0.0" > "$sdk/bin/cache/dart-sdk/version"
}
versions
export CHECK_MAX_S=0 # no wall-limit watcher in the copy (another second a run); selftest.sh limits each test file

printf '* text=auto\n' > "$repo/.gitattributes"
printf '.dart_tool/\npubspec_overrides.yaml\n*.local.json\n' > "$repo/.gitignore"
mkdir -p "$repo/tools/tests" "$repo/newgame/scripts"
echo 'echo "iospack test" >> "${STUB_LOG:?}"' > "$repo/tools/tests/ios-pack-test.sh"
echo 'echo "tools test" >> "${STUB_LOG:?}"' > "$repo/tools/selftest.sh"
echo "# gd" > "$repo/newgame/scripts/a.gd"
# For speed (about 2 s a check): affected.sh's folder list is made once by the real script, then only printed. The
# check-cache tests run the real one on every check.
deps="$(bash "$repo/tools/affected.sh" --deps-all)" || exit 2
printf "#!/usr/bin/env bash\ncat << 'DEPS'\n%s\nDEPS\n" "$deps" > "$repo/tools/affected.sh"
git -C "$repo" add . > /dev/null 2>&1
git -C "$repo" -c user.name=test -c user.email=test-address -c core.autocrlf=false commit -qm base
# The same line endings as the files written above: on Windows text=auto would check out CRLF.
git -C "$repo" -c core.autocrlf=false -c core.eol=lf worktree add -q --detach "$tmp/other" > /dev/null 2>&1
other="$tmp/other"
memory="$repo/.git/check-memory.tsv"

# at <worktree> [NAME=value ...] -- <check.sh args>: one check of that worktree on the stand-in SDK.
at() {
  local dir="$1"
  shift
  set_env "CHECK_DART=$sdk/bin/dart" "CHECK_FLUTTER=$sdk/bin/flutter"
  while [ "$1" != -- ]; do
    export "$1"
    shift
  done
  shift
  : > "$STUB_LOG"
  rc=0
  bash "$dir/tools/check.sh" "$@" > "$out" 2>&1 || rc=$?
  unset SELFTEST_ONLY SELFTEST_SKIP
}
forget() { rm -f "$memory"; }
is() { [ "$(ran)" = "$1" ] && [ "$(cached)" = "$2" ]; } # is <suites that ran> <suites that were CACHED>
check() { # check <case> <expression...>
  local name="$1" r=1
  shift
  "$@" && r=0
  report "$name" "$r"
}
# in_tree <worktree> <script>: runs the script with check-cache.sh loaded, as check.sh would load it.
in_tree() {
  (cd "$1" && CHECK_DART="$sdk/bin/dart" CHECK_FLUTTER="$sdk/bin/flutter" bash -c 'root="$PWD"; cached=0; . tools/check-cache.sh; '"$2")
}
