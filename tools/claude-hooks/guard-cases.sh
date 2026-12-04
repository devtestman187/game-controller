#!/usr/bin/env bash
# Scripted case table for guard.sh (PROOF-PLAN P1). Usage: bash guard-cases.sh [path to guard.sh]. Prints PASS/FAIL per row.
g="${1:-$(dirname "$0")/guard.sh}"; bad=0
mk() { python -c 'import json,sys;a=sys.argv[2:];print(json.dumps({"tool_name":sys.argv[1],"tool_input":dict(zip(a[::2],a[1::2]))}))' "$@"; }
case_() { # want tool key value [key value]
  w=$1; shift; mk "$@" | bash "$g" >/dev/null 2>&1; got=$?
  if [ "$got" = "$w" ]; then echo "PASS $w $*"; else echo "FAIL want $w got $got: $*"; bad=1; fi; }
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
# Narrowed rules (owner, 2026-12-04: "Yes, narrow it"): config writes and overrides denied; other config reads allowed;
# any shell mention of the hooks path or GIT_CONFIG denied (review of f30b7ff5); file tools checked by path only.
for c in 'git config --global core.hooksPath x' 'git -C . config core.hooksPath x' 'git config --unset core.hooksPath' \
  'git config --replace-all core.hooksPath x' 'git config --file .git/config core.hooksPath x' 'git config set core.hooksPath x' \
  'git config --edit' 'git config user.name x' 'git --config-env=core.hooksPath=X push origin m17' 'export GIT_CONFIG_GLOBAL=x' \
  'GIT_CONFIG=x git status'; do case_ $D Bash command "$c"; done
for c in '$env:GIT_CONFIG_COUNT = 1' '[Environment]::SetEnvironmentVariable("GIT_CONFIG_PARAMETERS","x")'; do case_ $D PowerShell command "$c"; done
for c in 'git config --get core.hooksPath' 'git config core.hooksPath' 'echo hooksPath'; do case_ $D Bash command "$c"; done
for c in "env 'GIT_CONFIG_COUNT'=1 'GIT_CONFIG_KEY_0'=core.hooksPath 'GIT_CONFIG_VALUE_0'=x git push origin feature/x" \
  "env GIT_CONFIG_COUNT\\=1 git push origin feature/x" "G=GIT_CONFIG_COUNT; export \$G=1" \
  "git -c \$'core.hooksPath=/dev/null' push origin feature/x" "git -c alias.c=config c core.hooksPath x" \
  "git-config core.hooksPath x" "printf '[core]\\n\\thooksPath = x\\n' >> ~/.gitconfig"; do case_ $D Bash command "$c"; done
for c in 'git config --list --show-origin' 'git config --get-all remote.origin.url' 'git config --get user.name' \
  'git -C E:/AI/game-controller-m17 config --get remote.origin.url'; do case_ $A Bash command "$c"; done
# Review r2 of f34899cd: quote-split, `--`, bundled and abbreviated forms (all denied by the old guard too).
for c in 'env GIT_CON""FIG_COUNT=1 GIT_CON""FIG_KEY_0=core.hooks""Path GIT_CON""FIG_VALUE_0=/dev/null git push origin feature/x' \
  'git commit -m x -c core.hooks"Path"=/dev/null' 'git -c core.hooks""Path=x push origin m17' 'git config user.name -- -x' \
  'git config -ge' 'git config -le' 'git config --unset-al x' 'git config --edi' 'git config'; do case_ $D Bash command "$c"; done
printf '%s' '{"tool_name":"Write","tool_input":"E:/AI/tvmem/x"}' | bash "$g" >/dev/null 2>&1; got=$?
if [ "$got" = 2 ]; then echo "PASS 2 Write non-dict input"; else echo "FAIL want 2 got $got: Write non-dict input"; bad=1; fi
case_ $A Write file_path 'E:\AI\m17-scoping\NOW.md' content 'notes on tvmem, phone-log, settings.json and E:/AI/CLAUDE.md -> ok'
case_ $A Grep pattern 'tvmem' path 'E:\AI\m17-scoping'
case_ $D Write file_path 'E:\AI\tvmem\x.txt' content 'x'
case_ $D Write file_path 'E:\AI\CLAUDE.md' content 'x'
case_ $D Grep pattern 'x' path 'E:\AI\tvmem'
exit $bad
