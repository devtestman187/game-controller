#!/usr/bin/env bash
# Pins the Sentry debug-symbol guards (M17 symbols1) in the release workflow, the Codemagic
# file and the iOS fallback workflow by reading them with grep and awk: no network, no build.
# The Play uploads must skip manual runs, the GitHub Release must stay tag-only, the
# symbol uploads and the test event must stay wired, and no token or DSN may be echoed.
#
#   bash tools/tests/symbols-guard-test.sh [release.yml] [codemagic.yaml]
#
# Prints PASS <case> / FAIL <case> per case, then the failed case numbers, and exits 1 if
# any case failed. Arguments default to the repo's release.yml and codemagic.yaml.
set -u

root="$(cd "$(dirname "$0")/../.." && pwd)" || exit 2
release="${1:-$root/.github/workflows/release.yml}"
codemagic="${2:-$root/codemagic.yaml}"
fallback="$root/.github/workflows/ios-fallback.yml"
for f in "$release" "$codemagic" "$fallback"; do
  [ -f "$f" ] || { echo "missing file: $f" >&2; exit 2; }
done

fails=0
cases=0
failed=""

# steps <file>: one "step name|if" line for each named step that has an `if:` (release.yml layout).
steps() {
  awk '/^      - name: /{ name=$0; sub(/^      - name: /, "", name); seen=0; next }
    /^      - /{ name=""; next }
    name != "" && !seen && /^        if: / { seen=1; ifl=$0; sub(/^        if: /, "", ifl); print name "|" ifl }' "$1"
}

# ios_block <file>: the ios-testflight workflow of codemagic.yaml (up to the next workflow).
ios_block() {
  awk '/^  ios-testflight:/{ f=1 } f && /^  [a-z][^ ]*:/ && !/^  ios-testflight:/ { exit } f' "$1"
}

# run <case> <label> <function>: counts the case and records a failure.
run() {
  local n="$1" label="$2"
  shift 2
  cases=$((cases + 1))
  if "$@"; then
    echo "PASS $n $label"
  else
    echo "FAIL $n $label"
    fails=$((fails + 1))
    failed="$failed $n"
  fi
}

case1() {
  local plays
  plays="$(steps "$release" | grep ' to Google Play|')"
  [ "$(printf '%s\n' "$plays" | grep -c ' to Google Play|')" -eq 2 ] &&
    [ "$(printf '%s\n' "$plays" | grep -cF "github.event_name != 'workflow_dispatch'")" -eq 2 ]
}

case2() {
  local gh
  gh="$(steps "$release" | grep '^GitHub Release|')"
  [ "$gh" = "GitHub Release|\${{ startsWith(github.ref, 'refs/tags/') }}" ]
}

case3() { ! grep -qF 'continue-on-error' "$release"; }

case4() { [ "$(grep -cE "^ *SENTRY_CLI_VERSION: '[0-9]+[.][0-9]+[.][0-9]+'" "$release")" -eq 1 ]; }

case5() {
  [ "$(grep -cF -e '--split-debug-info=build/symbols/android' "$release")" -eq 2 ] &&
    [ "$(grep -cF -e '--split-debug-info=build/symbols/windows' "$release")" -eq 1 ]
}

case6() {
  [ "$(grep -cF -e 'tools/sentry-upload.sh thumbparty-phone' "$release")" -eq 1 ] &&
    [ "$(grep -cF -e 'tools/sentry-upload.sh thumbparty-tv' "$release")" -eq 2 ]
}

case7() {
  local t
  t="$(steps "$release" | grep '^Send a test event')"
  [ -n "$t" ] && printf '%s' "$t" | grep -qF 'workflow_dispatch' &&
    grep -qF 'symbols-test-${{ github.run_id }}' "$release" &&
    grep -qF 'test event sent' "$release"
}

case8() {
  local f
  for f in "$release" "$codemagic"; do
    [ -z "$(grep 'echo' "$f" | grep -E 'SENTRY_AUTH_TOKEN|DSN_PHONE|DSN_TV' | grep -vF '::add-mask::')" ] || return 1
  done
}

case9() {
  [ "$(grep -cF -e '--obfuscate' "$release")" -eq 0 ] && [ "$(grep -cF -e '--obfuscate' "$codemagic")" -eq 0 ]
}

case10() {
  local blk sentry_step
  blk="$(ios_block "$codemagic")"
  sentry_step="$(printf '%s\n' "$blk" | awk '/name: Upload debug symbols to Sentry/{ f=1; next }
    f && /^      - |^    [a-z]/ { f=0 } f')"
  printf '%s\n' "$blk" | grep -qE '^ +- firestore$' &&
    printf '%s\n' "$blk" | grep -qE '^ +- sentry$' &&
    printf '%s\n' "$blk" | grep -qF -e '--split-debug-info=build/symbols/ios' &&
    printf '%s\n' "$blk" | grep -qF 'name: Upload debug symbols to Sentry' &&
    ! printf '%s\n' "$sentry_step" | grep -qF 'ignore_failure: true'
}

case11() { ! grep -qi 'sentry' "$fallback"; }

run 1 "both Play upload steps skip manual runs" case1
run 2 "GitHub Release step runs only for tags" case2
run 3 "release.yml has no continue-on-error" case3
run 4 "SENTRY_CLI_VERSION is an exact x.y.z" case4
run 5 "split-debug-info paths: android twice, windows once" case5
run 6 "sentry-upload calls: phone once, tv twice" case6
run 7 "test event step runs only on manual runs and uses the run id" case7
run 8 "no echo of SENTRY_AUTH_TOKEN or a DSN (except add-mask)" case8
run 9 "--obfuscate is in neither file" case9
run 10 "iOS TestFlight block: groups, ios symbols, Sentry upload step fails the build" case10
run 11 "ios-fallback.yml has no sentry text" case11

echo "$cases cases, $fails failed"
if [ "$fails" -gt 0 ]; then
  echo "failed cases:$failed"
  exit 1
fi
exit 0
