#!/usr/bin/env bash
# Tests the summary lines of tools/check.sh: the play-test count (the static count of systestWidgets(,
# testWidgets( and test( calls in packages/party_host/test/systest/*_test.dart, or in CHECK_SYSTEST_DIR when set;
# "count not available" when that folder is missing), and that the summary and FAIL lines name the
# newest thumbparty-check-* folder, never a path, a timestamp or the temp folder.
#
#   bash tools/tests/check-summary-test.sh
#
# Like check-failfast-test.sh: the stubs log every call and exit with STUB_FORMAT_RC or STUB_TEST_RC,
# and every case runs only format and the protocol suite, so no real test runs. Prints PASS <case> /
# FAIL <case> (with what check.sh printed) and exits 1 if any case failed.
set -u
export CHECK_CACHE=0 # the cases rerun the same stub tree with other outcomes: no result cache

cd "$(dirname "$0")/../.." || exit 2
check="$(pwd)/tools/check.sh"
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/check-summary-XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT
export TMPDIR="$tmp/tmp" # check.sh keeps its per-check logs here, removed with $tmp
mkdir -p "$TMPDIR" || exit 2

fails=0
cases=0
pass() { echo "PASS $1"; }
fail() { echo "FAIL $1"; fails=$((fails + 1)); }

# report <case> <0 passed | 1 failed>: on a failure, show what check.sh printed.
report() {
  cases=$((cases + 1))
  if [ "$2" = 0 ]; then
    pass "$1"
  else
    fail "$1"
    sed 's/^/    | /' "$out"
  fi
}

out="$tmp/out.txt"
last() { tail -n 1 "$out"; }
ends_with() { # <suffix>: 0 when the last line of the run ends with it
  case "$(last)" in
    *"$1") return 0 ;;
  esac
  return 1
}
clean() { # 0 when no line of the run holds the temp folder, a timestamp or an absolute path
  ! grep -qF "$tmp" "$out" && ! grep -qE '[0-9]{8}-[0-9]{6}|(^|[ (:])/|[A-Za-z]:[/\\]' "$out"
}

# The stubs, as in check-failfast-test.sh.
cat > "$tmp/stub-body.sh" <<'FIXTURE'
echo "$stub_name $*" >> "${STUB_LOG:?}"
case "${1:-}" in
  format) rc="${STUB_FORMAT_RC:-0}" ;;
  analyze) rc="${STUB_ANALYZE_RC:-0}" ;;
  pub) rc=0 ;; # a fresh worktree has no packages yet, so check.sh gets them first
  *) rc="${STUB_TEST_RC:-0}"; echo "+1: All tests passed!" ;;
esac
exit "$rc"
FIXTURE
cat > "$tmp/dart" <<'FIXTURE'
#!/usr/bin/env bash
stub_name=dart
. "$(dirname "$0")/stub-body.sh"
FIXTURE
cat > "$tmp/flutter" <<'FIXTURE'
#!/usr/bin/env bash
stub_name=flutter
. "$(dirname "$0")/stub-body.sh"
FIXTURE
chmod +x "$tmp/dart" "$tmp/flutter"

# set_env [NAME=value ...]: the stub environment for the next run, then these overrides; a case
# never sees the CHECK_SYSTEST_DIR of the one before.
set_env() {
  unset CHECK_SYSTEST_DIR
  export STUB_LOG="$tmp/calls.txt" CHECK_DART="$tmp/dart" CHECK_FLUTTER="$tmp/flutter"
  export STUB_FORMAT_RC=0 STUB_TEST_RC=0
  for assignment in "$@"; do export "$assignment"; done
}

rc=0
run() { # <check.sh args>: runs check.sh on the stubs, storing rc and out
  : > "$STUB_LOG"
  rc=0
  bash "$check" "$@" > "$out" 2>&1 || rc=$?
}

# real: the count of the systest folder as written by hand (52 after countdown1, 71 after opening1a, 93 after seating58,
# 94 after fix1, 107 after latejoin slice 1, 121 after opening1b part A, 126 after opening1b part B slice 1, 127 after opening1b slice B6, 129 after maphome part C on m17, 130 after map-home A1, 132 after A3, 134 after A7b, 136 after merging m17 (map-home C), 151 after map-home B1, 154 after map-home B5-B6, 157 after map-home B10, 163 after the map-home beat, road crew and way-on cases, 166 after the topbar1 header cases, 169 after the topbar1 Part B cases, 171 after cd10 (CD10b, CD10c), 172 after playbugs (S-music), 173 after transitions (S-route), 174 after maplife (S-map-life), 181 after the citymusic feature (city music and city night tests), 183 after maplife2 slice 1 (S-map-lamps, S-map-life2), 184 after the skipped stop-after-life reproduction), 193 after startseq (S-play-here-night, S-transitions), 195 after the flaky-batch vote helper tests (Dec 9), 197 after polish A5d (S-bolts-tunable, 2026-12-10), 199 after polish B1b-2 (S-guide-cards, 2026-12-10), 200 after polish B2a (S-winner-structure, 2026-12-10), 202 after polish F1c (S-guide-skip x2, 2026-12-10), 203 after cityread F1 (the MH13 way-on clearance file, 2026-12-10), 204 after M4c (4743a140, 2026-12-10), 211 after map-redesign 1a (7 skipped system cases, 2026-12-11), 215 after map-redesign 4c (4 board-time opening cases, 2026-12-12), not counted with the grep check.sh uses, so a wrong pattern in check.sh
# cannot pass this case. A feature that adds play tests updates this number.
# 2026-12-12 (map motion mo1): 221 after the six skipped map-motion cases (map_motion_cases_test.dart).
# 2026-12-12 (revealtime): 222 after the S-map-time-reveal play test (map_redesign_cases_test.dart).
# 2026-12-13 (windup-4 slice 4g): 227 after the five Wind-Up Rally night cases (wind_up_rally_night_test.dart, W1-W4 plus the W4 tablet control).
# 2026-12-13 (windup-5 slice 5d): 228 after the W5 Drift case (wind_up_rally_night_test.dart).
# 2026-12-13 (windup-6 slice 6-1): 228 still; the W4 tablet control became the W6 phone-host round case (wind_up_rally_night_test.dart).
# 2026-12-14 (followups2 slice D): 229 after the mounted-across-rounds S-map-time-reveal case (map_redesign_cases_test.dart).
# 2026-12-15 (carsize S2d): 230 after the W7 Car size 50% case (wind_up_rally_night_test.dart).
# 2026-12-15 (city-rush-look 1b item 3): 231 after the New look City Rush end-screen case (city_look_on_round_test.dart).
# 2026-12-15 (race-bar S5b): 232 after the map home Settings button case (maphome_settings_test.dart).
# 2026-12-15 (race-bar S5c): 234 after the W8 race bar and W9 Settings-between-games cases (race_bar_cases_test.dart).
# 2026-12-15 (race-bar fix1): 235 after the how-to wait that runs out under Game settings case (maphome_settings_test.dart).
# 2026-12-15 (race-bar fix2): 236 after the how-to wait that runs out under the End night dialog case (maphome_settings_test.dart).
# 2026-12-17 (godot-host step 2E): 238 after the two Godot-host night cases (godot_night_test.dart).
# 2026-12-17 (godot-host run 8 stall): 244 after the pump-pending-while-Godot-in-front case (settle_pause_test.dart); the
# static count was already 243 on the branch tip, so this also catches up the earlier drift from 238.
# 2026-12-17 (godot-phone slice B): 245 after the S-godot-input case (godot_input_night_test.dart).
# 2026-12-19 (godot-match 3, D3): 247 after the two S-godot-home-2d cases (godot_home_matches_2d_test.dart).
# 2026-12-19 (godot-match 3, D4): 249 after the two S-godot-home-gaps cases (godot_home_gaps_test.dart).
# 2026-12-19 (godot-match 3, N2): 250 after the S-godot-tv-vote-night case (godot_tv_vote_night_test.dart).
# 2026-12-19 (godot-ios): 253 after three more settle cases (settle_pause_test.dart).
real=253
count_tail="Play tests (systest, static count of systestWidgets(, testWidgets( and test( calls in packages/party_host/test/systest)"

# (a) a passing run's last line ends with the static count of the real systest folder
set_env
run format protocol
if [ "$rc" = 0 ] && ends_with "$count_tail: $real."; then report "(a) passing run: the last line ends with the count of packages/party_host/test/systest" 0
else report "(a) passing run: the last line ends with the count of packages/party_host/test/systest" 1; fi

# (b) CHECK_SYSTEST_DIR: a folder with three test calls says 3; a missing folder says count not available
mkdir -p "$tmp/systest-three"
cat > "$tmp/systest-three/sample_test.dart" <<'FIXTURE'
void main() {
  test('first', () {});
  testWidgets('second', (tester) async {});
  systestWidgets('third', (tester) async {});
}
FIXTURE
set_env "CHECK_SYSTEST_DIR=$tmp/systest-three"
run format protocol
if [ "$rc" = 0 ] && ends_with "$count_tail: 3."; then report "(b) a folder with three test calls: the count is 3" 0
else report "(b) a folder with three test calls: the count is 3" 1; fi
set_env "CHECK_SYSTEST_DIR=$tmp/no-such-folder"
run format protocol
if [ "$rc" = 0 ] && ends_with "$count_tail: count not available."; then report "(b) a missing folder: count not available" 0
else report "(b) a missing folder: count not available" 1; fi

# (c) a failing run (stub rc 1) prints the same count in its last line
set_env STUB_TEST_RC=1
run format protocol
if [ "$rc" = 1 ] && ends_with "$count_tail: $real." && grep -qF '1 failed: protocol' "$out"; then
  report "(c) failing run: the last line ends with the same count" 0
else report "(c) failing run: the last line ends with the same count" 1; fi

# (d) no line of a passing or a failing run names the temp folder, a thumbparty-check- timestamp or a path
set_env
run format protocol
ok=0
clean || ok=1
set_env STUB_TEST_RC=1
run format protocol
clean || ok=1
report "(d) no line of a passing or failing run holds the temp folder, a timestamp or an absolute path" "$ok"

# (e) the FAIL line and the summary name the newest thumbparty-check-* folder and the suite's own log file
set_env STUB_TEST_RC=1
run format protocol
if grep -qF 'log: protocol.log in the newest thumbparty-check-* folder under the system temp dir' "$out" &&
  ends_with 'Logs: newest thumbparty-check-* folder under the system temp dir. '"$count_tail: $real."; then
  report "(e) the FAIL line names protocol.log; the summary says newest thumbparty-check-* folder" 0
else report "(e) the FAIL line names protocol.log; the summary says newest thumbparty-check-* folder" 1; fi

echo "$cases cases, $fails failed"
[ "$fails" = 0 ]
