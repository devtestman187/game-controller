#!/usr/bin/env bash
# Tests what counts in the memory of passed check parts that every worktree of a repo shares, part 1 of 2: the same
# bytes in two worktrees are remembered; another byte, line ending, ignored override or ignored file in newgame/ is not;
# a failed, skipped or narrowed part is never remembered; the off switch works. Part 2 (the file itself) is
# check-memory-store-test.sh.
#
#   bash tools/tests/check-memory-test.sh
#
# The setup is in tools/tests/check-memory-lib.sh. Prints PASS <case> / FAIL <case> and exits 1 if any case failed.
. "$(dirname "$0")/check-memory-lib.sh"

at "$repo" -- protocol look
at "$other" -- protocol look
check "a second worktree with the same files runs nothing" is "" "look protocol"
at "$other" CHECK_CACHE=0 -- protocol
check "CHECK_CACHE=0 runs what is remembered" is protocol ""
at "$other" -- --no-cache protocol
check "--no-cache runs what is remembered" is protocol ""

printf '// protocoL\n' > "$other/packages/protocol/lib/protocol.dart"
at "$other" -- protocol look
check "one changed byte reruns that part there" is protocol look

printf '// protocol\r\n' > "$other/packages/protocol/lib/protocol.dart"
at "$other" -- protocol look
check "other line endings are other files" is protocol look

# The script passes of the tools suite are shared too: their keys tell line endings apart.
script_key='content_key packages/protocol; echo "$cache_key"'
file=packages/protocol/lib/protocol.dart
printf '// protocol\n' > "$other/$file"
a="$(in_tree "$repo" "$script_key")"
b="$(in_tree "$other" "$script_key")"
check "a script's key is the same in both worktrees" eval '[ -n "$a" ] && [ "$a" = "$b" ]'

# A clean checkout with other line endings than the recorded one: git's index holds the same blob, so only the
# line-ending lines of the key tell the two apart.
checkout_as() { # checkout_as <true|false> <crlf|lf>: the file of the second worktree, checked out again
  rm "$other/$file"
  git -C "$other" -c core.autocrlf="$1" -c core.eol="$2" checkout-index -f -u -- "$file"
}
checkout_as true crlf
c="$(in_tree "$other" "$script_key")"
crs="$(tr -cd '\r' < "$other/$file" | wc -c)" # not grep: Git Bash's grep drops the CR
modified="$(git -C "$other" ls-files -m)"
check "a clean checkout with other line endings gives another script key" \
  eval '[ -z "$modified" ] && [ "$crs" -gt 0 ] && [ -n "$c" ] && [ "$c" != "$a" ]'
checkout_as false lf

echo "dependency_overrides:" > "$other/packages/protocol/pubspec_overrides.yaml"
c="$(in_tree "$other" "$script_key")"
check "an ignored pubspec_overrides.yaml changes a script's key" eval '[ -n "$c" ] && [ "$c" != "$a" ]'

at "$other" -- protocol look # the override written above is still there
check "an ignored pubspec_overrides.yaml reruns that part" is protocol look
rm "$other/packages/protocol/pubspec_overrides.yaml"

# Under newgame/ an ignored file's name counts for the suites a pack reads it in (one shell: three keys of each).
mapfile -t k < <(in_tree "$other" 'f=newgame/scripts/mine.local.json
  keys() { for s in newgame iospack; do suite_key $s; echo "$cache_key"; done; }
  keys; echo "{}" > "$f"; keys; rm "$f"; keys')
for i in 0:newgame 1:iospack; do
  s="${i#*:}" i="${i%:*}"
  check "an ignored file's name under newgame/ changes the $s key, and only while it is there" \
    eval '[ -n "${k[i]}" ] && [ "${k[i+2]}" != "${k[i]}" ] && [ "${k[i+4]}" = "${k[i]}" ]'
done

# unrecorded <name>...: the memory has no line of any of them.
unrecorded() {
  local name
  for name in "$@"; do
    awk -F '\t' -v n="$name" '$1 == n { found = 1 } END { exit found }' "$memory" 2> /dev/null ||
      { [ ! -e "$memory" ] || return 1; }
  done
}
forget
at "$repo" STUB_FAIL_SUITE=protocol CHECK_SKIP=metrics -- protocol metrics
check "a failed part is never remembered" eval '[ "$rc" != 0 ] && unrecorded protocol'
check "a skipped part is never remembered" unrecorded metrics

forget
at "$repo" SELFTEST_ONLY=a-test.sh -- tools runner
check "a tools run narrowed by SELFTEST_ONLY is never remembered" \
  eval '[ "$rc" = 0 ] && [ "$(grep -c "tools test" "$STUB_LOG")" = 2 ] && unrecorded tools runner'
forget
at "$repo" SELFTEST_SKIP=a-test.sh -- runner
check "a runner run narrowed by SELFTEST_SKIP is never remembered" \
  eval '[ "$rc" = 0 ] && [ "$(grep -c "tools test" "$STUB_LOG")" = 1 ] && unrecorded runner'

finish
