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

printf '// protocoL\n' > "$other/packages/protocol/lib/protocol.dart"
at "$other" -- protocol look
check "one changed byte reruns that part there" is protocol look

printf '// protocol\r\n' > "$other/packages/protocol/lib/protocol.dart"
at "$other" -- protocol look
check "other line endings are other files" is protocol look

# The script passes of the tools suite are shared too: their keys tell line endings apart.
script_key='content_key packages/protocol; echo "$cache_key"'
c="$(in_tree "$other" "$script_key")"
printf '// protocol\n' > "$other/packages/protocol/lib/protocol.dart"
a="$(in_tree "$repo" "$script_key")"
b="$(in_tree "$other" "$script_key")"
check "a script's key is the same in both worktrees and another one for CRLF" \
  eval '[ -n "$a" ] && [ "$a" = "$b" ] && [ "$c" != "$a" ]'

echo "dependency_overrides:" > "$other/packages/protocol/pubspec_overrides.yaml"
at "$other" -- protocol look
check "an ignored pubspec_overrides.yaml reruns that part" is protocol look
rm "$other/packages/protocol/pubspec_overrides.yaml"

at "$repo" -- iospack
echo "{}" > "$other/newgame/scripts/mine.local.json"
at "$other" -- iospack
check "an ignored file under newgame/ reruns iospack" is iospack ""
rm "$other/newgame/scripts/mine.local.json"
at "$other" -- iospack
check "without it iospack is remembered" is "" iospack

forget
at "$repo" STUB_FAIL_SUITE=protocol -- protocol
at "$other" -- protocol
check "a failed part is never remembered" is protocol ""
forget
at "$repo" CHECK_SKIP=protocol -- protocol
at "$other" -- protocol
check "a skipped part is never remembered" is protocol ""

forget
at "$repo" SELFTEST_ONLY=a-test.sh -- tools runner
at "$repo" -- tools runner
check "a tools run narrowed by SELFTEST_ONLY is never remembered" is "tools tools" ""
forget
at "$repo" SELFTEST_SKIP=a-test.sh -- runner
at "$repo" -- runner
check "a runner run narrowed by SELFTEST_SKIP is never remembered" is tools ""

forget
at "$repo" -- protocol
at "$other" CHECK_CACHE=0 -- protocol
check "CHECK_CACHE=0 runs what is remembered" is protocol ""
at "$other" -- --no-cache protocol
check "--no-cache runs what is remembered" is protocol ""

finish
