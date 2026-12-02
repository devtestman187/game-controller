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
# A JSON object cut off after its first field starts with { but does not parse: UNKNOWN with the JSON reason, not a count.
printf '%s\n' '{"num_turns": 40,' > "$tmp/unparsed.json"
run "$tmp/unparsed.json" "$synthetic_tree"
ok=0
[ "$rc" = 2 ] || ok=1
[ "$(tail -n 1 "$out")" = 'refusals: UNKNOWN JSON does not parse' ] || ok=1
report unparsed-json-unknown "$ok" "(rc $rc, last: $(tail -n 1 "$out"))"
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

# One Bash denial per case. denial only adds the case (name, class, command) and its JSON denial to two lists; the
# checks run once, at the end, on one log, so the script does not start a dart process per case (under 60 s in all).
# The command is written in single quotes in this file, so no $ is expanded here.
denial() { # denial <name> <STOP|COUNTED> <command>
  local cmd
  cmd="$(printf '%s' "$3" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g')"
  printf '%s\t%s\n' "$1" "denials $2 $3" >> "$tmp/cases.txt"
  printf '%s,\n' "{\"tool_name\": \"Bash\", \"tool_input\": {\"command\": \"$cmd\"}}" >> "$tmp/denials.txt"
}

# Rule 7 (options), rule 4 (file writers, bash scripts), rule 8 (variables) and rule 9 (for loops): STOP.
# Rule 6 (owner decision, Dec 1): a path outside the tree is COUNTED when every other rule passes, so these two are COUNTED.
denial counted-grep-e-outside-path COUNTED 'grep -e foo /etc/passwd'
denial counted-sed-outside-path COUNTED "sed -e 's/a/b/' /etc/hosts"
denial stop-grep-ex-etc-passwd STOP 'grep -ex /etc/passwd'
denial stop-grep-attached-f STOP 'grep -f/etc/x lib/a.dart'
denial stop-sed-long-expression STOP "sed --expression='1w /etc/x' lib/a.dart"
denial stop-sed-attached-e-w STOP 'sed -es/a/b/w/etc/x lib/a.dart'
denial stop-sed-i STOP 'sed -i s/a/b/ lib/a.dart'
denial stop-sed-ni STOP 'sed -ni s/a/b/ lib/a.dart'
denial stop-sed-in-place STOP 'sed --in-place s/a/b/ lib/a.dart'
denial stop-find-fprint STOP 'find . -fprint x'
denial stop-sed-w-command STOP "sed -n 'w out.txt' lib/a.dart"
denial stop-sort-o STOP 'sort -o out lib/a.dart'
denial stop-uniq-two-operands STOP 'uniq a b'
denial stop-awk-redirect STOP "awk '{print > \"x\"}' lib/a.dart"
denial stop-var-cat-home STOP 'cat $HOME_X'
denial stop-var-echo-quoted STOP 'echo "$HOME_X"'
denial stop-for-var-list STOP 'for f in $x; do cat $f; done'
denial stop-for-rm STOP 'for f in lib/a.dart; do rm $f; done'
denial stop-for-absolute STOP 'for f in /etc/passwd; do cat $f; done'
denial stop-for-cd STOP 'for f in a; do cd ..; done'
denial stop-for-command-var STOP 'for f in a; do $f; done'
denial stop-for-no-done STOP 'for f in a; do cat $f'
denial stop-done-alone STOP 'done'
denial stop-bash-tools-subdir STOP 'bash tools/tests/sub/x.sh'
denial stop-dart-tool STOP 'dart tools/refusals.dart x'

# Rules 7, 8 and 9 as allowed: these are COUNTED (exit 0).
denial counted-grep-e COUNTED 'grep -e x lib/a.dart'
denial counted-sed-n-e COUNTED "sed -n -e '1p' lib/a.dart"
denial counted-grep-rnE COUNTED 'grep -rnE "x" lib'
denial counted-grep-A3 COUNTED 'grep -A3 -n x lib/a.dart'
denial counted-grep-include COUNTED 'grep --include=*.dart -rn x lib'
denial counted-sed-range COUNTED "sed -n '1,5p' lib/a.dart"
denial counted-sed-subst COUNTED "sed 's/word/x/' lib/a.dart"
denial counted-sort-u COUNTED 'sort -u x'
denial counted-uniq-c COUNTED 'uniq -c x'
denial counted-echo-rc COUNTED 'echo "rc=$?"'
denial counted-pipestatus COUNTED 'dart analyze lib/a.dart; echo "rc=${PIPESTATUS[0]}"'
denial counted-grep-dollar-end COUNTED "grep 'a\$' lib/a.dart"
denial counted-tests-script-pipe COUNTED 'bash tools/tests/x.sh 2>&1 | tail -n 20'
denial counted-for-grep COUNTED 'for f in lib/*.dart; do grep -n x $f; done'
denial counted-for-cat-echo COUNTED 'for f in lib/a.dart lib/b.dart; do cat "$f"; echo "$f"; done'

# Wave 3 review holes: xargs runs the operand and script checks on its inner command; sed -f reads a script file, so it is
# STOP; awk's system is STOP with or without a space before the paren; a $'...' or $"..." word is a path start.
denial stop-xargs-sed-w-tmp STOP "xargs sed 'w /tmp/x' lib/a.dart"
denial stop-xargs-sed-n-w STOP "xargs sed -n 'w x' lib/a.dart"
denial stop-xargs-xargs-find-delete STOP 'xargs xargs find . -delete'
denial stop-xargs-xargs-sed-w STOP "xargs xargs sed 'w /tmp/x' lib/a.dart"
denial counted-xargs-xargs-grep COUNTED 'xargs xargs grep x'
denial stop-sed-f-script STOP 'sed -f lib/x.sed lib/a.dart'
denial stop-sed-n-f-script STOP 'sed -n -f x.sed lib/a.dart'
denial stop-awk-system-space STOP "awk 'BEGIN{system (\"touch x\")}' lib/a.dart"
denial stop-awk-system-spaced-brace STOP "awk 'BEGIN { system(\"x\") }' lib/a.dart"
denial stop-cat-dollar-single STOP "cat \$'/etc/passwd'"
denial stop-cat-dollar-double STOP 'cat $"/etc/passwd"'
# Guards: these are STOP or COUNTED already and must stay so.
denial guard-grep-E-etc-passwd COUNTED 'grep -E x /etc/passwd'
denial guard-sed-subst-w-flag STOP "sed 's/a/b/w x' lib/a.dart"
denial guard-sed-subst-e-flag STOP "sed 's/a/b/e' lib/a.dart"
denial guard-sed-e-command STOP "sed 'e touch x' lib/a.dart"
denial guard-grep-f-inside-tree COUNTED 'grep -f x.txt lib/a.dart'
denial guard-grep-f-etc COUNTED 'grep -f /etc/x lib/a.dart'
denial guard-awk-v-counted COUNTED "awk -v x=1 '{print \$1}' lib/a.dart"

# Regression guards: these pass on the old checker too. git grep -O (a cluster with O) opens files in a pager and --op... is
# its long form; --outp... is an abbreviation of --output. Only grep has -O and --op here; git log -O or git grep -n is COUNTED.
denial stop-git-grep-nOls STOP 'git grep -nOls x'
denial stop-git-grep-Oless STOP 'git grep -Oless x'
denial stop-git-grep-open-files STOP 'git grep --open-files-in-pager=less x'
denial stop-git-grep-op STOP 'git grep --op x'
denial stop-git-diff-outp STOP 'git diff --outp=../x'
denial stop-git-diff-quoted-output STOP 'git diff --out""put=../x'
denial counted-git-grep-n COUNTED 'git grep -n x'
denial counted-git-grep-only-matching COUNTED 'git grep --only-matching x'
denial counted-git-log-oneline COUNTED 'git log --oneline'
denial counted-git-log-O COUNTED 'git log -O x'

# Review 1 and 2 holes: a file writer (find -fls), a sed script file in a cluster (-nf), grep's --file= form, and git's
# abbreviations of --output: --out, --ou and --outx are STOP (fail closed: git takes any unique abbreviation).
denial stop-find-fls STOP 'find . -fls out'
denial stop-sed-nf-script STOP 'sed -nf script.sed f'
denial stop-grep-file-equals STOP 'grep --file=pats x'
denial stop-git-diff-out STOP 'git diff --out=../x'
denial stop-git-diff-ou STOP 'git diff --ou=../x'
denial stop-git-diff-outx STOP 'git diff --outx=../x'

# The checks for all the denial cases above, on one log named denials.json (so the job is "denials"): line k of the
# output must be case k, the total line must count the cases, and the exit code must be 1 if any case is STOP.
{
  printf '%s\n' '{"num_turns": 40, "duration_ms": 60000, "permission_denials": ['
  sed '$ s/,$//' "$tmp/denials.txt"
  printf '%s\n' ']}'
} > "$tmp/denials.json"
run "$tmp/denials.json" "$synthetic_tree"
n="$(grep -c . "$tmp/cases.txt")"
stops="$(cut -f 2 "$tmp/cases.txt" | grep -c '^denials STOP ')"
want_rc=0
[ "$stops" = 0 ] || want_rc=1
ok=0
[ "$(tail -n 1 "$out")" = "refusals: $n stop $stops counted $((n - stops))" ] || ok=1
[ "$(grep -c . "$out")" = $((n + 1)) ] || ok=1
[ "$rc" = "$want_rc" ] || ok=1
report denials-total-and-exit-code "$ok" "(rc $rc, want $want_rc, last: $(tail -n 1 "$out"))"
k=0
while IFS=$'\t' read -r name want_line; do
  k=$((k + 1))
  got="$(sed -n "${k}p" "$out")"
  ok=0
  [ "$got" = "$want_line" ] || ok=1
  report "$name" "$ok" "(rc $rc, first: $got)"
done < "$tmp/cases.txt"

[ "$fails" = 0 ] || exit 1
