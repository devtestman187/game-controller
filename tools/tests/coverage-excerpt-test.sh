#!/usr/bin/env bash
# Tests the excerpt tools/coverage.sh prints for a failed package, without flutter: a fake flutter (first on
# PATH) records its arguments and prints a canned expanded log with 45 sound-engine lines before one failing
# testWidgets, then exits 1; a fake dart exits 0. The excerpt must name the test (on the [E] line and on the
# line after "The test description was:") and its reason (the line after "Which:"), must leave the sound
# lines out, the run must use --reporter expanded, and the FAIL line must give the passed count.
#
#   bash tools/tests/coverage-excerpt-test.sh
#
# Prints PASS <case> / FAIL <case> (captured output indented) and exits 1 if any case failed.
set -u

cd "$(dirname "$0")/../.." || exit 2
dir="$(mktemp -d)" || exit 2
trap 'rm -rf "$dir"' EXIT
mkdir -p "$dir/bin"
args="$dir/flutter-args.txt"
out="$dir/coverage.out"

fails=0
verdict() { # <case> <ok 0/1>
  if [ "$2" = 1 ]; then
    echo "PASS $1"
  else
    echo "FAIL $1 (exit $rc)"
    grep -v 'Sound engine' "$out" | head -30 | sed 's/^/    out: /'
    fails=$((fails + 1))
  fi
}

cat > "$dir/bin/flutter" <<'FAKE'
#!/usr/bin/env bash
echo "$*" > "$FAKE_FLUTTER_ARGS"
for i in $(seq 1 45); do
  printf '      18:13:%02d.%03d [sound] Sound engine could not start, sounds are off: SoLoudBackendNotInitedException: The player is not initialized (on the C++ side).\n' "$((i % 60))" "$i"
done
cat <<'LOG'
00:00 +0: loading test/demo_test.dart
00:00 +0: demo failing widget test
══╡ EXCEPTION CAUGHT BY FLUTTER TEST FRAMEWORK ╞════════════════════════════════════════════════════
The following TestFailure was thrown running a test:
Expected: a value greater than <1>
  Actual: <1>
   Which: is not a value greater than <1>
demo reason

When the exception was thrown, this was the stack:
#4      main.<anonymous closure> (file:///demo_test.dart:5:5)
This was caught by the test expectation on the following line:
  file:///demo_test.dart line 5
The test description was:
  demo failing widget test
════════════════════════════════════════════════════════════════════════════════════════════════════
00:00 +3 -1: demo failing widget test [E]
  Test failed. See exception logs above.
  The test description was: demo failing widget test

00:00 +3 -1: Some tests failed.

Failing tests:
  test/demo_test.dart: demo failing widget test
LOG
exit 1
FAKE
printf '#!/usr/bin/env bash\nexit 0\n' > "$dir/bin/dart"
chmod +x "$dir/bin/flutter" "$dir/bin/dart"

FAKE_FLUTTER_ARGS="$args" TMPDIR="$dir" PATH="$dir/bin:$PATH" bash tools/coverage.sh --no-gen protocol > "$out" 2>&1
rc=$?

ok=0
[ "$rc" = 1 ] && ok=1
verdict exit-code-1 "$ok"

ok=0
grep -q 'demo failing widget test \[E\]' "$out" && ok=1
verdict names-test-on-E-line "$ok"

ok=0
grep -q '^ *demo failing widget test$' "$out" && ok=1
verdict names-test-after-description "$ok"

ok=0
grep -q '^ *demo reason$' "$out" && ok=1
verdict reason-after-which "$ok"

ok=0
grep -q 'Sound engine' "$out" && ok=0 || ok=1
verdict no-sound-lines "$ok"

ok=0
grep -q -- '--reporter expanded' "$args" && ok=1
verdict reporter-expanded "$ok"

ok=0
grep -q 'FAIL  packages/protocol .*(3 passed, exit 1,' "$out" && ok=1
verdict fail-line-passed-count "$ok"

[ "$fails" = 0 ] || exit 1
