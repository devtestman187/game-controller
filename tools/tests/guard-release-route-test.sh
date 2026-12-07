#!/usr/bin/env bash
# Route test for the Claude guard (ownerroute): the main push and the one release command are allowed, everything near them stays denied.
# Usage: bash tools/tests/guard-release-route-test.sh [path to guard.sh]   (default: the worktree's own guard)
# Exit codes of the guard: 0 = allowed, 2 = denied. Prints PASS/FAIL per case in table order; exit 1 on any FAIL.
g="${1:-$(dirname "$0")/../claude-hooks/guard.sh}"; [ -f "$g" ] || { echo "no guard at $g" >&2; exit 2; }
bad=0; n=0; par="${GUARD_CASES_JOBS:-4}"
out="$(mktemp -d)" || exit 2; trap 'rm -rf "$out"' EXIT
mk() { python -c 'import json,sys;a=sys.argv[2:];print(json.dumps({"tool_name":sys.argv[1],"tool_input":dict(zip(a[::2],a[1::2]))}))' "$@"; }
case_() { # want tool key value [key value]
  local w=$1; shift; n=$((n + 1))
  { mk "$@" | bash "$g" >/dev/null 2>&1; got=$?
    if [ "$got" = "$w" ]; then echo "PASS $w $*"; else echo "FAIL want $w got $got: $*"; fi; } > "$out/$(printf '%04d' "$n")" &
  while [ "$(jobs -rp | wc -l)" -ge "$par" ]; do wait -n; done; }
D=2; A=0
M="$(git -C "$(dirname "$0")" worktree list --porcelain | awk '/^worktree /{p=substr($0,10)} /^branch refs\/heads\/m17$/{print p; exit}')"
[ -n "$M" ] || { echo "no worktree has branch m17 checked out" >&2; exit 2; }
MW="${M//\//\\}"
N='Phones and tablets now use the whole screen: the top bar is gone, with floating Pause and menu buttons in the corner. One menu on every screen for the code, connection, controller mode and settings. The host start card shows the join code and fits 7-8 long names. A Connection lost banner offers Retry now. Between games the city map is home on every phone, with tap-for-details on tokens and gates. The puzzle mirror clears the new buttons.'
R="bash tools/release.sh m17.6 \"$N\" --yes"
# Allowed
for c in 'git push origin m17:refs/heads/main' "cd $M && git push origin m17:refs/heads/main" "git -C $M push origin m17:refs/heads/main" \
  "$R" "cd $M && $R" 'git push origin m17' 'git push origin feature/x'; do case_ $A Bash command "$c"; done
case_ $A Bash command "$R" description 'Cut the release' run_in_background true
# Denied: pushes
for c in 'git push origin main' 'git push origin HEAD:main' 'git push origin HEAD:refs/heads/main' 'git push origin m17:main' \
  'git push origin feature/x:refs/heads/main' 'git push origin +m17:refs/heads/main' 'git push origin :refs/heads/main' \
  'git push --force origin m17:refs/heads/main' 'git push origin m17:refs/heads/main refs/tags/m17.6' \
  'git push origin refs/tags/m17.6:refs/tags/m17.6' 'git push origin m17.6' 'git push origin --tags'; do case_ $D Bash command "$c"; done
# Denied: release command variants and other routes to the release path
for c in "$R; rm -rf x" "$R && echo x" "$R | tee x" "$R"$'\n'"echo x" "bash tools/release.sh m17.6 \"$N\"" \
  "bash tools/release.sh m17.6 --yes \"$N\"" "bash tools/release.sh x1 \"$N\" --yes" 'bash tools/release.sh m17.6 "a $(date) b" --yes' \
  'bash tools/release.sh m17.6 "a `date` b" --yes' 'bash tools/release.sh m17.6 "a \"b\" c" --yes' 'bash tools/release.sh m17.6 "a/b" --yes' \
  "bash tools/release.sh m17.6 'notes' --yes" "cd $(dirname "$M")/other && $R" "bash $M/tools/release.sh m17.6 \"$N\" --yes" \
  'bash tools/release.sh --status' 'cat tools/release.sh' 'git tag -a m17.6 -m x' 'gh release create m17.6'; do case_ $D Bash command "$c"; done
case_ $D PowerShell command "$R"
case_ $D mcp__terminal__run_in_terminal command "$R" cwd "$MW"
case_ $D Edit file_path "$MW\\tools\\claude-hooks\\guard.sh" old_string a new_string b
wait
cat "$out"/*
! grep -q '^FAIL' "$out"/* || bad=1
echo "guard-release-route-test: $([ "$bad" = 0 ] && echo 'all cases PASS' || echo 'some cases FAIL')"
exit $bad
