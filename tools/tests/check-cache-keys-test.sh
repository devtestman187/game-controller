#!/usr/bin/env bash
# Tests tools/check.sh's result cache (tools/check-cache.sh), part 3 of 6: a changed pubspec.lock or
# tools/check.sh reruns every suite.
# Part 1 is check-cache-test.sh.
#
#   bash tools/tests/check-cache-keys-test.sh
#
# The setup (a temp git repo with stub dart and flutter) is in tools/tests/check-cache-lib.sh.
# Prints PASS <case> / FAIL <case> and exits 1 if any case failed.
. "$(dirname "$0")/check-cache-lib.sh"

# Case 7: a changed pubspec.lock or tools/check.sh reruns every suite.
set_env
run $SUITES
edit pubspec.lock
set_env
run $SUITES
if [ "$rc" = 0 ] && [ "$(ran)" = "$ALL" ]; then r=0; else r=1; fi
report "a changed pubspec.lock reruns all ten suites" "$r"
set_env
run $SUITES
edit tools/check.sh
set_env
run $SUITES
if [ "$rc" = 0 ] && [ "$(ran)" = "$ALL" ]; then r=0; else r=1; fi
report "a changed tools/check.sh reruns all ten suites" "$r"

# Case 8: a change under packages/party_host, a board lib the look lint reads, reruns look (and host).
prime
edit packages/party_host/lib/party_host.dart
set_env
run $SUITES
if [ "$rc" = 0 ] && [ "$(ran)" = "host look" ]; then r=0; else r=1; fi
report "a change under the look lint's board lib party_host reruns the look suite" "$r"

# Case 9: a change under packages/rally_game, the other board lib the look lint reads, reruns look (rally has no
# dependents in this copy, so look alone).
mk_pkg packages/rally_game
prime
edit packages/rally_game/lib/rally_game.dart
set_env
run $SUITES
if [ "$rc" = 0 ] && [ "$(ran)" = "look" ]; then r=0; else r=1; fi
report "a change under the look lint's board lib rally_game reruns the look suite" "$r"

# Case 10: a change under docs/briefs/m17/m17prep, a folder the host and phone tests read, reruns host and phone only.
mkdir -p "$repo/docs/briefs/m17/m17prep"
echo "# night" > "$repo/docs/briefs/m17/m17prep/night.md"
prime
edit docs/briefs/m17/m17prep/night.md
set_env
run $SUITES
if [ "$rc" = 0 ] && [ "$(ran)" = "host phone" ]; then r=0; else r=1; fi
report "a change under docs/briefs/m17/m17prep reruns the host and phone suites only" "$r"

# Case 11: the iospack check (the committed iPhone pack against newgame/) has its own key, and phone's key leaves
# the pack's folder out. One priming run, then one edit per case: each run records its passes for the next.
mkdir -p "$repo/tools/tests" "$repo/newgame/scripts" "$repo/controller_app/ios/GodotMap" "$repo/controller_app/ios/Runner"
echo 'echo "iospack test" >> "${STUB_LOG:?}"' > "$repo/tools/tests/ios-pack-test.sh" # logs like a suite stub
echo "pack" > "$repo/controller_app/ios/GodotMap/Runner.pck"
echo "plist" > "$repo/controller_app/ios/Runner/Info.plist"
echo "# gd" > "$repo/newgame/scripts/a.gd"
echo "* text=auto" > "$repo/.gitattributes"
set_env
run $SUITES iospack
# reruns_only <file> <suites that must run> <case>
reruns_only() {
  edit "$1"
  set_env
  run $SUITES iospack
  if [ "$rc" = 0 ] && [ "$(ran)" = "$2" ]; then r=0; else r=1; fi
  report "$3" "$r"
}
reruns_only controller_app/ios/GodotMap/Runner.pck "iospack" "a changed iPhone pack reruns iospack and not phone"
reruns_only newgame/scripts/a.gd "iospack" "a change under newgame/ reruns iospack"
reruns_only tools/tests/ios-pack-test.sh "iospack" "a changed ios-pack-test.sh reruns iospack"
reruns_only .gitattributes "iospack" "a changed .gitattributes reruns iospack"
reruns_only controller_app/ios/Runner/Info.plist "phone" "another controller_app/ios file still reruns phone"

finish
