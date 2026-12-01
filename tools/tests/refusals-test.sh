#!/usr/bin/env bash
# Tests tools/refusals.dart on the guards1 fixtures: every row of fixtures/expected.tsv gives the total
# line and the exit code; the synthetic logs also check the class of each denial line, in order.
# Also checks UNKNOWN for a log without the field, a short run, a broken file and a missing file, a
# text cut at 300 characters, and a newline in a command printed as backslash-n.
#   bash tools/tests/refusals-test.sh
set -u
cd "$(dirname "$0")/../.." || exit 2
fixtures=docs/briefs/m17/guards1/fixtures
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/refusals-test-XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT
fails=0
out="$tmp/out.txt"
synthetic_tree=/work/tree

report() { # report <name> <ok 0|1> <detail>
  if [ "$2" = 0 ]; then
    echo "PASS $1"
  else
    echo "FAIL $1 $3"
    fails=$((fails + 1))
  fi
}
run() { # run <log> <tree> : stdout in $out, exit code in rc
  # Git Bash would rewrite a tree such as /work/tree into a Windows path before dart sees it: keep it as given.
  rc=0
  MSYS_NO_PATHCONV=1 dart tools/refusals.dart "$1" --tree "$2" > "$out" 2> "$tmp/err.txt" || rc=$?
}
unknown() { # unknown <name> <log>: one line "refusals: UNKNOWN <reason>" and exit 2
  run "$2" "$synthetic_tree"
  local ok=0
  [ "$rc" = 2 ] || ok=1
  [ "$(grep -c . "$out")" = 1 ] || ok=1
  grep -q '^refusals: UNKNOWN .' "$out" || ok=1
  report "$1" "$ok" "(rc $rc, last: $(tail -n 1 "$out"))"
}

# Rows of expected.tsv: name, tree, refusals, stop, counted, exit. Lines starting with # are skipped.
# The fixtures are checked out with CRLF line ends, so the carriage returns are removed as they are read.
while IFS=$'\t' read -r name tree want_refusals want_stop want_counted want_exit; do
  case "$name" in '#'* | '') continue ;; esac
  run "$fixtures/$name.json" "$tree"
  last="$(tail -n 1 "$out")"
  ok=0
  class_diff=""
  [ "$last" = "refusals: $want_refusals stop $want_stop counted $want_counted" ] || ok=1
  [ "$rc" = "$want_exit" ] || ok=1
  case "$name" in
    syn-counted | syn-stop | syn-mixed)
      grep -v '^refusals:' "$out" | cut -d ' ' -f 2 > "$tmp/classes.txt"
      tr -d '\r' < "$fixtures/expected-$name.txt" > "$tmp/expected.txt"
      if ! cmp -s "$tmp/classes.txt" "$tmp/expected.txt"; then
        ok=1
        class_diff="$(diff "$tmp/expected.txt" "$tmp/classes.txt" | head -n 8 | sed 's/^/    | /')"
      fi
      ;;
  esac
  report "$name" "$ok" "(rc $rc, last: $last)"
  [ -z "$class_diff" ] || echo "$class_diff"
done < <(tr -d '\r' < "$fixtures/expected.tsv")

unknown nofield "$fixtures/nofield.json"
unknown short-long-run "$fixtures/short-long-run.json"
unknown broken "$fixtures/broken.json"
unknown missing-file "$fixtures/no-such-log.json"

# A denial text longer than 300 characters is cut at 300: "rm " plus 297 a's is the 300-character text.
a400="$(head -c 400 /dev/zero | tr '\0' a)"
a297="$(head -c 297 /dev/zero | tr '\0' a)"
printf '%s\n' "{\"num_turns\": 40, \"duration_ms\": 60000, \"permission_denials\": [{\"tool_name\": \"Bash\", \"tool_input\": {\"command\": \"rm $a400\"}}]}" > "$tmp/longtext.json"
run "$tmp/longtext.json" "$synthetic_tree"
ok=0
[ "$(head -n 1 "$out")" = "longtext STOP rm $a297" ] || ok=1
[ "$rc" = 1 ] || ok=1
report long-text-cut-at-300 "$ok" "(rc $rc, first: $(head -n 1 "$out" | cut -c 1-60))"

# A newline in a command is printed as the two characters backslash-n, on one line.
printf '%s\n' '{"num_turns": 40, "duration_ms": 60000, "permission_denials": [{"tool_name": "Bash", "tool_input": {"command": "ls lib\nrm x"}}]}' > "$tmp/newline.json"
run "$tmp/newline.json" "$synthetic_tree"
ok=0
[ "$(head -n 1 "$out")" = 'newline STOP ls lib\nrm x' ] || ok=1
[ "$(grep -c . "$out")" = 2 ] || ok=1
report newline-printed-as-backslash-n "$ok" "(rc $rc, first: $(head -n 1 "$out"))"

[ "$fails" = 0 ] || exit 1
