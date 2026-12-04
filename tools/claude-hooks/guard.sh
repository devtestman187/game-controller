#!/usr/bin/env bash
# tools/claude-hooks/guard.sh - Claude Code PreToolUse hook (Bash, PowerShell, Read, Edit, Write, Grep, Glob).
# Exit 2 + stderr = the call is denied and the reason goes back to the model. Fails closed (no python = deny).
# Bash/PowerShell: the whole command text is checked. It normalizes `git -C dir`, `git -c k=v`, `--git-dir=`,
# `git.exe`, backslashes and case before matching, so prefix-only deny rules can't be sidestepped. Quoted text
# that merely mentions a verb is also blocked (false positive by design).
# File tools (Read, Edit, Write, NotebookEdit, Grep, Glob): only the path fields are checked, never the content.
# Limit: variable indirection ($g=...; git $g) and base64 are not caught.
here="$(cd "$(dirname "$0")" && pwd)"
py=""; for c in python python3 py; do "$c" -c 1 >/dev/null 2>&1 && { py="$c"; break; }; done   # python3 may be the Windows Store stub
[ -n "$py" ] || { echo "guard: no working python, failing closed" >&2; exit 2; }
parsed="$("$py" -I -c 'import sys,json
sys.stdout.reconfigure(encoding="utf-8",errors="replace")
d=json.loads(sys.stdin.buffer.read()); t=d.get("tool_name",""); i=d.get("tool_input",{})
if not isinstance(i,dict): i={"v":i}
print(t)
pk={"Read":["file_path"],"Edit":["file_path"],"Write":["file_path"],"NotebookEdit":["notebook_path"],"Grep":["path","glob"],"Glob":["path","pattern"]}.get(t,list(i.keys()))
print(" ".join(str(i.get(k,"")) for k in pk).replace("\r"," ").replace("\n"," "))
def f(v):
    if isinstance(v,dict):
        for x in v.values(): f(x)
    elif isinstance(v,list):
        for x in v: f(x)
    else: print(v)
f(i)' 2>/dev/null)" || { echo "guard: unreadable hook input, failing closed" >&2; exit 2; }
parsed="$(printf '%s' "$parsed" | tr -d '\015')"   # python on Windows prints CRLF
tool="$(sed -n 1p <<<"$parsed")"; paths="$(sed -n 2p <<<"$parsed")"; raw="$(tail -n +3 <<<"$parsed")"
raw="$(tr '\\' '/' <<<"$raw")"; paths="$(tr '\\' '/' <<<"$paths")"
low="${raw,,}"; plow="${paths,,}"
deny() { echo "guard: blocked - $1. Do not work around it; say so in the digest and continue elsewhere." >&2; exit 2; }
has() { [[ $g =~ $1 ]]; }

# 1. Paths nobody may touch. Shell tools: the whole command text; file tools: the path fields only.
if [[ $tool =~ ^(Bash|PowerShell)$ ]]; then scan="$low"; else scan="$plow"; fi
[[ $scan =~ thumby-lines|tvmem|phone-log|privacy-names ]] && deny "private area (thumby-lines, tvmem, phone logs, privacy list)"

# 2. Protected files: hooks, settings, markers, .git. Edit/Write tools (by path), or Bash with a write verb.
prot='e:/ai/claude\.md|\.git/|tools/githooks|tools/claude-hooks|\.claude/|settings(\.local)?\.json|verify-pass'
if [[ $tool =~ ^(Write|Edit|NotebookEdit)$ ]] && [[ $plow =~ $prot ]]; then deny "protocol file (owner edits it by hand)"; fi

[[ $tool =~ ^(Bash|PowerShell)$ ]] || exit 0
g="$(tr -s ' \t' ' ' <<<"$low" | sed -E 's/\bgit(\.exe)?( +(-c|--git-dir|--work-tree|--namespace)([ =]+("[^"]*"|[^ ]+))| +--no-pager| +-p| +--[a-z-]+=[^ ]+)+/ git/g; s/\bgit(\.exe)? +/git /g')"
# note: -C is lowercased to -c above, so `git -C dir` is stripped by the same rule.

has '(^|[ ;&|(])git push[^;&|]* (-f|--force[a-z-]*|--mirror|--delete|--prune|--tags|--all)( |$)' && deny "force/delete/tags push"
has 'git push[^;&|]* [+:][^ ]' && deny "forced or delete refspec"
okref='^(feature/[a-z0-9._/-]+|m17|head)(:(refs/heads/)?(feature/[a-z0-9._/-]+|m17))?$'
while read -r seg; do
  set -f; set -- ${seg#git push}; set +f; args=()
  for a; do case "$a" in -*) ;; *) args+=("$a");; esac; done
  [ "${args[0]:-}" = origin ] && [ "${#args[@]}" -ge 2 ] || deny "git push must name origin and a branch"
  for a in "${args[@]:1}"; do [[ $a =~ $okref ]] || deny "push of '$a' (only m17 and feature/*; main and tags are the owner's)"; done
done < <(grep -oE 'git push[^;&|]*' <<<"$g")

has 'git tag' && ! has 'git tag +(-l|--list|-n)' && deny "git tag (owner only)"
has '(^|[ ;&|(])gh(\.exe)? +(release|repo +(edit|delete|rename)|secret|auth|ruleset|workflow|api|run +rerun)' && deny "gh release, settings, any gh api, run rerun (owner only)"
# hooksPath and GIT_CONFIG: overrides denied on the raw text (before git options are stripped); reads allowed.
re_env='(^|[^a-z0-9_])git_config[a-z0-9_]*[[:space:]]*='
re_set='(export|declare|typeset|setenv|setenvironmentvariable|env:)[^;&|]*git_config'
re_hp='(^|[[:space:]])(-c[[:space:]]*.?|--config-env[=[:space:]]*.?)core\.hookspath'
[[ $low =~ $re_env || $low =~ $re_set ]] && deny "GIT_CONFIG environment override"
[[ $low =~ $re_hp ]] && deny "hooksPath override on a git command"
has 'release\.sh|thumb-release|codemagic|testflight|fastlane' && deny "release or build path (owner only)"
has 'check_[a-z_]*=|machine_lock_skip' && has 'mark-verified|check\.sh|git push' && deny "CHECK_* or MACHINE_LOCK_SKIP set on a check, mark-verified or push (narrows the gate)"
has '--no-verify|--no-gpg-sign|husky|git_dir=|--no-hooks' && deny "bypass of hooks"
# git config: reads (--get*, --list, -l, --show-origin, one key, `get`/`list`) allowed; any write denied.
while read -r seg; do
  set -f; set -- ${seg#git config}; set +f; pos=0; w=0; skip=0; first=""
  for a; do
    if [ $skip = 1 ]; then skip=0; continue; fi
    case "$a" in
      --add|--replace-all|--unset|--unset-all|--remove-section|--rename-section|--edit|-e) w=1;;
      -f|--file|--blob|--type|--default|--comment) skip=1;;
      -*) ;;
      *) pos=$((pos+1)); [ $pos = 1 ] && first="$a";;
    esac
  done
  case "$first" in set|unset|edit|rename-section|remove-section) w=1;; get|list) pos=$((pos-1));; esac
  { [ $w = 1 ] || [ $pos -ge 2 ]; } && deny "git config write (owner only)"
done < <(grep -oE 'git config[^;&|]*' <<<"$g")
has 'git +(reset +--hard|clean|stash|rebase|filter-[a-z]+|gc|prune|update-ref|reflog +(expire|delete)|worktree +(remove|prune|move|repair)|branch +(-[a-z]*d|--delete|-m|-[a-z]*f)|checkout +(-f|--force|--|\.)|restore +(\.|--source)|switch +(-f|--force|--discard)|add +(-[a-z]*a|--all|-u|--update|\.( |$)|\*|-f|--force)|commit[^;&|]* --amend)' && deny "destructive git (reset --hard, clean, stash, add -A, amend, branch -D, worktree remove...)"
has '(^|[ ;&|(])(rm|rmdir|del|erase|rd|remove-item|ri|mv|move-item|robocopy)( |$)|find [^;&|]*-delete' && has 'game-controller|ai/backups|\.git( |/|$)|worktree' && deny "delete or move of a worktree, backup or .git"
has '(>|tee |sed +-i|set-content|add-content|out-file|new-item|copy-item|(^|[ ;&|(])(cp|mv|rm|ln|chmod|touch) )' && [[ $low =~ $prot ]] && deny "write to a protocol file or the verify marker (only tools/mark-verified.sh writes it)"
exit 0
