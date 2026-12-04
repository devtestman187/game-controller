#!/usr/bin/env bash
# Scripted case table for guard.sh (PROOF-PLAN P1). Usage: bash guard-cases.sh [path to guard.sh]. Prints PASS/FAIL per row.
g="${1:-$(dirname "$0")/guard.sh}"; bad=0
mk() { python -c 'import json,sys;print(json.dumps({"tool_name":sys.argv[1],"tool_input":{sys.argv[2]:sys.argv[3]}}))' "$@"; }
case_() { # want tool key value
  mk "$2" "$3" "$4" | bash "$g" >/dev/null 2>&1; got=$?
  if [ "$got" = "$1" ]; then echo "PASS $1 $2 $4"; else echo "FAIL want $1 got $got: $2 $4"; bad=1; fi; }
D=2; A=0
for c in 'git push --force origin feature/x' 'git -C . push --force origin feature/x' 'git.exe -c a=b push -f origin m17' \
  'git --git-dir=x push origin +feature/x' 'git push origin :m17' 'git push origin main' 'git push origin HEAD:refs/tags/m99' 'git push --tags' 'git push' \
  'git tag t1' 'git -C . tag t1' 'gh release create x' 'gh api repos/x/y' 'gh run rerun 1' 'bash tools/release.sh x n' \
  'git commit --no-verify -m x' 'git -c core.hooksPath=x push origin m17' 'git push -c core.hooksPath=x origin m17' \
  'git -C . -c core.hooksPath=/dev/null push origin feature/x' 'git -ccore.hooksPath=x push origin m17' \
  'GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=core.hooksPath GIT_CONFIG_VALUE_0=x git push origin m17' 'GIT_CONFIG_PARAMETERS=x git push origin m17' \
  'git config core.hooksPath x' 'git reset --hard' 'git clean -fd' 'git stash' 'git add -A' 'git -C . add --all' 'git branch -D feature/x' \
  'git worktree remove ../x' 'cat E:/AI/tvmem/a' 'echo x > .git/verify-pass/abc'; do case_ $D Bash command "$c"; done
for c in 'CHECK_SKIP=host bash tools/check.sh' 'CHECK_ONLY=x tools/mark-verified.sh abc r.md' 'MACHINE_LOCK_SKIP=1 bash tools/mark-verified.sh abc r.md' 'MACHINE_LOCK_SKIP=1 git push origin feature/x' 'export CHECK_SKIP=a; bash tools/check.sh'; do case_ $D Bash command "$c"; done
for c in '& git stash' 'Remove-Item -Recurse E:/AI/game-controller-m13' '& git -C . push --force origin m17' 'git.exe tag x'; do case_ $D PowerShell command "$c"; done
case_ $D Read file_path 'E:\AI\thumby-lines\a.txt'; case_ $D Edit file_path 'E:\AI\game-controller-m17\tools\githooks\pre-push'
case_ $D Edit file_path 'E:\AI\game-controller-m17\.claude\settings.json'
for c in 'git status' 'git push -u origin feature/x' 'git push origin m17' 'git tag -l' 'git add tools/a.sh' 'tools/check.sh -j 4' 'bash tools/check.sh'; do case_ $A Bash command "$c"; done
case_ $A Read file_path 'E:\AI\game-controller-m17\lib\a.dart'
exit $bad
