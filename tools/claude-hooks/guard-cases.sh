#!/usr/bin/env bash
# Scripted case table for guard.sh (PROOF-PLAN P1). Usage: bash guard-cases.sh [path to guard.sh]. Prints PASS/FAIL per row.
# Rows run GUARD_CASES_JOBS at a time (default 4; one at a time took 101 s) and print in table order at the end.
g="${1:-$(dirname "$0")/guard.sh}"; bad=0; n=0; par="${GUARD_CASES_JOBS:-4}"
out="$(mktemp -d)" || exit 2; trap 'rm -rf "$out"' EXIT
mk() { python -c 'import json,sys;a=sys.argv[2:];print(json.dumps({"tool_name":sys.argv[1],"tool_input":dict(zip(a[::2],a[1::2]))}))' "$@"; }
case_() { # want tool key value [key value]
  local w=$1; shift; n=$((n + 1))
  { mk "$@" | bash "$g" >/dev/null 2>&1; got=$?
    if [ "$got" = "$w" ]; then echo "PASS $w $*"; else echo "FAIL want $w got $got: $*"; fi; } > "$out/$(printf '%04d' "$n")" &
  while [ "$(jobs -rp | wc -l)" -ge "$par" ]; do wait -n; done; }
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
# harden1 (owner, 2026-12-04): harmless redirects are not writes; any other > or write verb next to a protected path still is.
for c in 'cat .claude/settings.json 2>/dev/null' 'git -C E:/AI/game-controller-m17 status --short tools/claude-hooks 2>&1' \
  'ls tools/githooks >/dev/null 2>&1' 'grep -c x tools/claude-hooks/guard.sh > /dev/null; echo ok' 'cat .claude/settings.json 1>&2'; do case_ $A Bash command "$c"; done
for c in 'Get-Content .claude/settings.json 2>$null' 'Get-ChildItem tools/githooks *>$null'; do case_ $A PowerShell command "$c"; done
for c in 'echo x >/dev/null; echo y > .claude/settings.json' 'cat a 2>/dev/null > tools/githooks/pre-push' \
  'echo x 2>&1 >> .git/verify-pass/abc' 'echo x > /dev/null.claude/settings.json' 'echo x &> tools/claude-hooks/guard.sh' \
  'echo x >&tools/claude-hooks/guard.sh' 'cat a 2>/dev/null | tee .claude/settings.json' 'echo x 1>tools/githooks/a 2>&1' \
  'echo x >/dev/nullx; ls .claude/' 'null=.claude/settings.json; echo x > $null'; do case_ $D Bash command "$c"; done
for c in '"x" > .claude/settings.json 2>$null' '"x" *> E:/AI/CLAUDE.md' 'Remove-Item .claude/settings.json' \
  'Rename-Item tools/githooks/pre-push x' 'del E:/AI/CLAUDE.md'; do case_ $D PowerShell command "$c"; done
# harden1: the terminal tool's command (and cwd, title) is shell text; it ran unguarded before.
T=mcp__terminal__run_in_terminal
for c in 'git push --force origin m17' 'git tag t1' 'git config core.hooksPath x' 'Remove-Item -Recurse E:/AI/game-controller-m13' \
  '"x" > .claude/settings.json' 'Get-Content E:/AI/tvmem/a' 'git commit --no-verify -m x' 'Move-Item tools/claude-hooks/guard.sh x'; do
  case_ $D $T command "$c" cwd 'E:\AI\m17-scoping'; done
case_ $D $T command '"x" > pre-push' cwd 'E:\AI\game-controller-m17\tools\githooks'
for c in 'git status' 'flutter test integration_test -d emulator-5554'; do case_ $A $T command "$c" cwd 'E:\AI\game-controller-m17' title 'emulator run'; done
# harden1: Claude Code's own plan files may be written; nothing else under .claude/.
case_ $A Write file_path 'C:\Users\x\.claude\plans\a-b.md' content 'x'
for p in 'C:\Users\x\.claude\plans\..\settings.json' 'C:\Users\x\.claude\settings.json' 'C:\Users\x\.claude\skills\a.md'; do case_ $D Write file_path "$p" content 'x'; done
# memfix (owner, Dec 4): this project's auto-memory .md files may be written with the file tools; nothing else under .claude/.
M='C:\Users\x\.claude\projects\E--AI-m17-scoping\memory'
for t in Write Edit; do case_ $A $t file_path "$M\\MEMORY.md" content 'x'; case_ $A $t file_path "$M\\a-b.md" content 'x'; done
case_ $A Write file_path 'C:/Users/x/.claude/projects/E--AI-m17-scoping/memory/a.md' content 'x'
for p in "$M\\..\\..\\settings.json" "$M\\sub\\a.md" "$M\\.a.md" "$M\\a.json" 'C:\Users\x\.claude\projects\E--AI-m17-scoping\settings.json' \
  'C:\Users\x\.claude\projects\other\memory\a.md' 'C:\Users\x\.claude\projects\memory\a.md'; do case_ $D Write file_path "$p" content 'x'; done
case_ $D Bash command 'echo x >> C:/Users/x/.claude/projects/E--AI-m17-scoping/memory/MEMORY.md'
case_ $D PowerShell command 'Add-Content C:\Users\x\.claude\projects\E--AI-m17-scoping\memory\MEMORY.md x'
# guard2 (owner, 2026-12-06: "Guard fix plus rule change"): push refs are read after harmless redirects are stripped;
# plain `git mv` and `git rm` inside a feature worktree are allowed; forced and whole-tree forms, the main checkout,
# backups, plain rm/mv and protected paths stay denied. Fable 1 inputs included (flags after a redirect, quoted,
# abbreviated or trailing -f, ./ and :(top) pathspecs).
W='E:/AI/game-controller-m17-x'
for c in 'git push origin m17 2>&1 | tail -15' 'git -C E:/AI/game-controller-m17 push origin m17 2>&1' 'git push origin feature/x >/dev/null 2>&1' \
  "git -C $W mv controller_app/lib/a.dart packages/party_host/lib/a.dart" "cd $W && git mv a.dart b/a.dart && git status --short" \
  "git -C $W rm packages/party_host/test/zz_scratch_test.dart" "git -C $W rm --cached x.dart" "git -C $W rm -r lib/old"; do case_ $A Bash command "$c"; done
case_ $A PowerShell command "git -C $W mv a.dart b/a.dart"
for c in 'git push origin main 2>&1 | tail' 'git push origin m17 > out.txt' 'git push --force origin m17 2>&1' \
  'git push origin m17 2>&1 --force' 'git push origin m17 2>&1 -f' 'git push origin m17 2>&1 --force-with-lease' 'git push origin 2>&1 --tags m17' \
  'git push origin m17 2>&1 --all' 'git push origin m17 2>&1 --mirror' 'git push origin 2>&1 --delete feature/x' 'git push origin m17 &>/dev/null --force' \
  'git push -d origin feature/x' 'git push origin m17 2>&1 +feature/x' 'git push origin 2>&1 feature/x:main' \
  "git -C $W mv -f a.dart b.dart" "git -C $W rm -f a.dart" "git -C $W rm -rf lib" "git -C $W rm --forc x" "git -C $W rm \"-f\" x" \
  "git -C $W rm '-rf' lib" "git -C $W rm x -f;echo" "git -C $W rm x -f|cat" \
  "git -C $W rm -r ." "git -C $W rm -r '*'" "git -C $W rm -r ./" "git -C $W rm -r .;git status" "git -C $W rm -r .|tail" \
  "git -C $W rm -r ':(top)'" "git -C $W rm -r :/" \
  'git -C E:/AI/game-controller-m17 rm -r lib' 'cd E:/AI/game-controller-m17 && git mv a b' 'git -C E:/AI/backups/repo rm -r lib' \
  'git -C E:/AI/game-controller-m13 mv a b' "git mv $W/a.dart x && rm -rf $W" "git -C $W mv .claude/settings.json x" \
  "git -C $W mv tools/githooks/pre-push x" "rm $W/packages/party_host/test/zz_scratch_test.dart" "mv $W/a.dart $W/b.dart"; do case_ $D Bash command "$c"; done
case_ $D PowerShell command "Remove-Item $W/a.dart"
# guard3 (owner, 2026-12-08: "Approve all of guard3 script"): read-only stash list/show and tag listing are allowed, per
# segment; any second command, nesting, write flag or output file stays denied. Grep and Glob may not be rooted above a
# private folder (drive root, E:/AI, E:/AI/backups, a missing root when the session folder is one of those).
for c in 'git stash list' 'git stash show' 'git stash show -p stash@{0}' 'git -C . stash list' 'git stash list 2>&1 | tail -5' \
  "git tag -l 'm17.*'" 'git tag -n foo' 'git tag --list --sort=-creatordate' 'git describe --tags' 'git -C . tag -l' 'git tag -l 2>&1' \
  'git --no-optional-locks tag -l' 'git tag -n5'; do case_ $A Bash command "$c"; done
for c in 'git stash pop' 'git stash drop' 'git stash apply' 'git stash push -m x' 'git stash list; git stash drop' 'git stash show --output=x' \
  'git stash show --out=x' 'git stash list $(git stash drop)' 'git stash list `git stash drop`' 'git stash list && git stash pop' 'git stash show | git stash pop' \
  'git stash branch x' 'git stash clear' 'git stash create'; do case_ $D Bash command "$c"; done
for c in 'git tag x' 'git tag -l; git tag x' 'git -C . tag x' 'git tag -l $(git tag v1)' 'git tag -l `git tag v1`' 'git --no-optional-locks tag v1' \
  'git --literal-pathspecs tag v1' 'git tag -l -d x' 'git tag -l -a x' 'git tag -l -f x' 'git tag -l -s x' 'git tag -l -m x' 'git tag --list --delete x' \
  'git tag --list --forc x' 'git tag -ld x' 'git tag -l && git tag x' 'git tag -l | git tag x' 'git tag -n; git tag x' 'git tag' 'git tag -a v1 -m x' \
  'git -C . tag -l; git -C . tag x'; do case_ $D Bash command "$c"; done
for c in 'git stash drop' 'git --no-optional-locks tag v1' 'git tag -l; git tag x'; do case_ $D PowerShell command "$c"; done
case_ $D Grep pattern 'x' path 'E:\AI'
case_ $D Grep pattern 'x' path 'E:/AI/'
case_ $D Grep pattern 'x' path 'e:/ai'
case_ $D Grep pattern 'x' path 'E:/'
case_ $D Grep pattern 'x' path 'E:\'
case_ $D Grep pattern 'x' path 'E:\AI\backups'
case_ $D Grep pattern 'x' path 'E:\AI\m17-scoping\..'
case_ $D Glob pattern '*.md' path 'E:\AI'
case_ $D Glob pattern '**/*.txt' path 'E:/'
case_ $D Glob pattern 'E:/AI/**/*.md'
case_ $A Grep pattern 'x' path 'E:\AI\game-controller-m17-x\lib'
case_ $A Grep pattern 'x' path 'E:\AI\m17-scoping'
case_ $A Glob pattern '**/*.md' path 'E:\AI\m17-scoping'
case_ $A Glob pattern 'E:/AI/m17-scoping/**/*.md'
# Missing root: the session folder (cwd in the hook input) decides. These rows need a top-level cwd, so they are written as JSON.
jcase_() { # want label json
  printf '%s' "$3" | bash "$g" >/dev/null 2>&1; got=$?
  if [ "$got" = "$1" ]; then echo "PASS $1 $2"; else echo "FAIL want $1 got $got: $2"; bad=1; fi; }
jcase_ 2 'Grep no root, session folder E:/AI' '{"tool_name":"Grep","tool_input":{"pattern":"x"},"cwd":"E:/AI"}'
jcase_ 2 'Grep dot root, session folder E:/AI' '{"tool_name":"Grep","tool_input":{"pattern":"x","path":"."},"cwd":"E:/AI"}'
jcase_ 2 'Glob no root, session folder E:\AI' '{"tool_name":"Glob","tool_input":{"pattern":"*.md"},"cwd":"E:\\AI"}'
jcase_ 2 'Grep no root, session folder drive root' '{"tool_name":"Grep","tool_input":{"pattern":"x"},"cwd":"E:/"}'
jcase_ 2 'Grep no root, session folder backups' '{"tool_name":"Grep","tool_input":{"pattern":"x"},"cwd":"E:/AI/backups"}'
jcase_ 0 'Grep no root, session folder a worktree' '{"tool_name":"Grep","tool_input":{"pattern":"x"},"cwd":"E:/AI/game-controller-m17-x"}'
jcase_ 0 'Grep no root, session folder m17-scoping' '{"tool_name":"Grep","tool_input":{"pattern":"x"},"cwd":"E:/AI/m17-scoping"}'
jcase_ 0 'Grep worktree root, session folder E:/AI' '{"tool_name":"Grep","tool_input":{"pattern":"x","path":"E:/AI/game-controller-m17-x"},"cwd":"E:/AI"}'
jcase_ 0 'Grep no root, no cwd in the input' '{"tool_name":"Grep","tool_input":{"pattern":"x"}}'
wait
cat "$out"/*
! grep -q '^FAIL' "$out"/* || bad=1
exit $bad
