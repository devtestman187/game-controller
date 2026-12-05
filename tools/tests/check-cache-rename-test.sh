#!/usr/bin/env bash
# Tests tools/check.sh's result cache (tools/check-cache.sh), part 6 of 6: the key covers path and content, so
# a pure rename (same content, same order of the files) reruns the suite instead of coming back CACHED.
# Part 1 is check-cache-test.sh.
#
#   bash tools/tests/check-cache-rename-test.sh
#
# The setup (a temp git repo with stub dart and flutter) is in tools/tests/check-cache-lib.sh; this file adds a
# stub tools/selftest.sh (the tools suite's command) and a tracked docs file. Every rename keeps the order of
# the listed files, so a key over the blob hashes alone would not change. Prints PASS <case> / FAIL <case> and
# exits 1 if any case failed.
. "$(dirname "$0")/check-cache-lib.sh"

# The extra files: the stub selftest, a .gitignore (the cache file is not part of any key), one tracked docs file
# (the only file in docs/, so a rename there keeps its place), and a file last in connection that sorts first
# in protocol once moved.
cat > "$repo/tools/selftest.sh" << 'EOF'
#!/usr/bin/env bash
echo "tools selftest $*" >> "${STUB_LOG:?}"
echo "RESULT: ok: stub"
EOF
echo ".dart_tool/" > "$repo/.gitignore"
mkdir -p "$repo/docs"
echo "guide" > "$repo/docs/a.md"
echo "// moved" > "$repo/packages/connection/zz.dart"
git -C "$repo" add .gitignore docs/a.md

tools_runs() { grep -c '^tools selftest' "$STUB_LOG"; }

set_env

# Case (d), the control: the same tree twice is CACHED and nothing runs.
run protocol tools
run protocol tools
if [ "$rc" = 0 ] && [ "$(cached)" = "protocol tools" ] && [ "$(calls)" = 0 ]; then r=0; else r=1; fi
report "the same tree, nothing renamed, is CACHED (control)" "$r"

# Case (a): a package file renamed, same content, same order: the suite reruns.
mv "$repo/packages/protocol/lib/protocol.dart" "$repo/packages/protocol/lib/protocol_b.dart"
run protocol
if [ "$rc" = 0 ] && [ "$(ran)" = protocol ] && [ -z "$(cached)" ]; then r=0; else r=1; fi
report "a package file renamed, same content and order, reruns its suite" "$r"

# Case (b): a file moved between two folders of one suite (last in connection, first in protocol).
run connection
mv "$repo/packages/connection/zz.dart" "$repo/packages/protocol/aa.dart"
run connection
if [ "$rc" = 0 ] && [ "$(ran)" = connection ] && [ -z "$(cached)" ]; then r=0; else r=1; fi
report "a file moved between two folders of one suite reruns the suite" "$r"

# Case (c): a tracked file renamed anywhere in the repo: the tools suite reruns.
run tools
git -C "$repo" mv docs/a.md docs/b.md
run tools
if [ "$rc" = 0 ] && [ "$(tools_runs)" = 1 ] && [ -z "$(cached)" ]; then r=0; else r=1; fi
report "a tracked file renamed, same content and order, reruns the tools suite" "$r"

finish
