#!/usr/bin/env bash
# Tests how tools/mine.sh and tools/run-steps.sh (tests_first) run a tools/sim/*_test.dart file. A sim
# file is a plain script: it runs with `dart run` from the repository root (pass = exit 0), as
# tools/tests/sim-test.sh runs it, and never with `dart test`. A package's own tests still run with
# `dart test` or `flutter test`. Stub dart and flutter commands log their calls, so no real toolchain runs.
# Prints PASS <case> / FAIL <case> and exits 1 if any case failed.
#
#   bash tools/tests/sim-steps-test.sh
set -u

cd "$(dirname "$0")/../.." || exit 2
src="$(pwd)"
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/sim-steps-test-XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT

fails=0
cases=0
pass() { echo "PASS $1"; }
fail() { echo "FAIL $1"; fails=$((fails + 1)); }
report() { # report <case> <0 passed | 1 failed>: on a failure, show what the case printed
  cases=$((cases + 1))
  if [ "$2" = 0 ]; then pass "$1"; else fail "$1"; sed 's/^/    | /' "$out"; fi
}
last() { tail -n 1 "$out"; }

# The stubs log "<name> <args> @ <folder>" to STUB_LOG. dart run exits STUB_RUN_RC and prints STUB_RUN_OUT.
stub="$tmp/stub"
mkdir -p "$stub"
cat > "$stub/dart" <<'FIXTURE'
#!/usr/bin/env bash
printf 'dart %s @ %s\n' "$*" "$PWD" >> "${STUB_LOG:?}"
if [ "${1:-}" = run ]; then
  [ -n "${STUB_RUN_OUT:-}" ] && echo "$STUB_RUN_OUT"
  exit "${STUB_RUN_RC:-0}"
fi
exit 0
FIXTURE
cat > "$stub/flutter" <<'FIXTURE'
#!/usr/bin/env bash
printf 'flutter %s @ %s\n' "$*" "$PWD" >> "${STUB_LOG:?}"
exit 0
FIXTURE
chmod +x "$stub/dart" "$stub/flutter"
export STUB_LOG="$stub/log" STUB_RUN_RC=0 STUB_RUN_OUT=''

# The base worktree: a Flutter package and a plain Dart package, each with one test, and a tools folder.
base="$tmp/base"
mkdir -p "$base/tools/sim" "$base/app/lib" "$base/app/test" "$base/pure/lib" "$base/pure/test"
cp "$src/tools/mine.sh" "$src/tools/churn.sh" "$base/tools/"
printf 'name: app\n\nenvironment:\n  sdk: ^3.0.0\n  flutter: ">=3.0.0"\n\ndependencies:\n  flutter:\n    sdk: flutter\n' \
  > "$base/app/pubspec.yaml"
printf 'name: pure\n\nenvironment:\n  sdk: ^3.0.0\n\ndev_dependencies:\n  test: any\n' > "$base/pure/pubspec.yaml"
printf "const screen = 'screen';\n" > "$base/app/lib/screen.dart"
printf "import 'package:app/screen.dart';\n\nvoid main() {}\n" > "$base/app/test/screen_test.dart"
printf 'const core = 1;\n' > "$base/pure/lib/core.dart"
printf "import 'package:pure/core.dart';\n\nvoid main() {}\n" > "$base/pure/test/core_test.dart"
printf '# base\n' > "$base/README.md"
printf '.dart_tool/\n' > "$base/.gitignore" # mine.sh keeps its lock there, as in the real repository
git init -q "$base" || exit 2
git -C "$base" add -A || exit 2
git -C "$base" -c user.name=sim-steps-test -c user.email=sim-steps-test@example.com commit -qm base || exit 2

out="$tmp/out.txt"
rc=0
repo() { # <case>: a fresh copy of the base worktree, its path in $repo_path
  repo_path="$tmp/repo-$1"
  cp -a "$base" "$repo_path"
  git -C "$repo_path" update-index -q --refresh 2> /dev/null
  : > "$stub/log"
}
mine() { # <repo>: runs its tools/mine.sh from outside the repository, with the stubs
  rc=0
  ( cd "$tmp" && DART="$stub/dart" FLUTTER="$stub/flutter" MINE_TIMEOUT=60 bash "$1/tools/mine.sh" ) > "$out" 2>&1 || rc=$?
}

repo sim-pass
printf 'void main() {}\n' > "$repo_path/tools/sim/x_test.dart"
mine "$repo_path"
if [ "$rc" = 0 ] && grep -qF 'dart run tools/sim/x_test.dart' "$stub/log" && ! grep -qE '^dart test' "$stub/log" &&
  grep -qF 'OK tests tools/sim/x_test.dart' "$out" && last | grep -qF '1 package(s) tested'; then r=0; else r=1; fi
report "a touched tools/sim test runs with dart run from the root, not as a package test, and passes" "$r"

repo sim-fail
printf 'void main() {}\n' > "$repo_path/tools/sim/x_test.dart"
export STUB_RUN_RC=1 STUB_RUN_OUT='x_test: expected 2, got 3'
mine "$repo_path"
export STUB_RUN_RC=0 STUB_RUN_OUT=''
if [ "$rc" = 1 ] && grep -qF 'FAILED tests tools/sim/x_test.dart' "$out" && grep -qF 'expected 2, got 3' "$out" &&
  last | grep -qF 'RESULT: FAILED'; then r=0; else r=1; fi
report "a touched tools/sim test that exits 1 prints FAILED tests and mine.sh exits 1" "$r"

repo pkg-tests
printf '// touched\n' >> "$repo_path/app/test/screen_test.dart"
printf '// touched\n' >> "$repo_path/pure/test/core_test.dart"
mine "$repo_path"
if [ "$rc" = 0 ] && grep -qF 'flutter test test/screen_test.dart' "$stub/log" &&
  grep -qF 'dart test test/core_test.dart' "$stub/log" && ! grep -qF 'dart run' "$stub/log" &&
  last | grep -qF '2 package(s) tested'; then r=0; else r=1; fi
report "a touched package test still runs with flutter test or dart test, and no sim script runs" "$r"

# tf_run <case> <exit code of dart run>: tests_first on a new tools/sim test in a temp git repo, with the
# runner's notes, findings and stop replaced by lines in $notes (the stop exits 1, as the runner's does).
tf_run() {
  local name="$1" repo="$tmp/tf-$1" notes="$tmp/notes-$1.txt"
  mkdir -p "$repo/tools/sim" && git -C "$repo" init -q || return 1
  printf 'base\n' > "$repo/README.md"
  git -C "$repo" add -A || return 1
  git -C "$repo" -c user.name=sim-steps-test -c user.email=sim-steps-test@example.com commit -qm base || return 1
  printf 'void main() {}\n' > "$repo/tools/sim/x_test.dart"
  : > "$stub/log"
  : > "$notes"
  rc=0
  ( cd "$repo" || exit 2
    PATH="$stub:$PATH" STUB_RUN_RC="$2"
    export PATH STUB_RUN_RC
    WORK="$tmp/work-$name" B="$tmp/brief-$name" SIZE_STOP=380
    mkdir -p "$WORK" "$B"
    . "$src/tools/run-steps.sh"
    note() { echo "NOTE: $*" >> "$notes"; }
    finding() { echo "FINDING: $*" >> "$notes"; }
    stop() { echo "STOP: $*" >> "$notes"; exit 1; }
    tests_first s1
  ) > "$out" 2>&1 || rc=$?
  cat "$notes" >> "$out"
}

tf_run new-sim-fails-on-old 1
if [ "$rc" = 0 ] && grep -qF 'NOTE: tests-first ok: tools/sim/x_test.dart fails on the old code' "$out" &&
  ! grep -q '^FINDING' "$out" && grep -qE '^dart run tools/sim/x_test\.dart @ .*old-[0-9]+$' "$stub/log"; then r=0; else r=1; fi
report "a new tools/sim test that fails on the old code is a tests-first ok, run from the worktree root" "$r"

tf_run new-sim-passes-on-old 0
if [ "$rc" = 1 ] &&
  grep -qF 'FINDING: tests-first: tools/sim/x_test.dart passes on the old code, so it does not prove new behaviour' "$out" &&
  grep -qF 'STOP: tests-first: tools/sim/x_test.dart pass on the old code' "$out"; then r=0; else r=1; fi
report "a new tools/sim test that passes on the old code is a finding and stops the runner" "$r"

if [ "$fails" -gt 0 ]; then echo "$fails of $cases case(s) failed"; exit 1; fi
echo "$cases case(s) passed"
exit 0
