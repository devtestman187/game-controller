#!/usr/bin/env bash
# tools/claude-hooks/guard.sh - Claude Code PreToolUse hook (Bash, PowerShell, mcp__terminal__run_in_terminal, Read, Edit, Write, Grep, Glob).
# Exit 2 + stderr = the call is denied and the reason goes back to the model. Fails closed (no python = deny).
# Bash/PowerShell/the terminal tool: the whole command text is checked (the terminal tool's cwd and title too). It normalizes `git -C dir`, `git -c k=v`, `--git-dir=`,
# `git.exe`, every bare `--flag` after git, backslashes and case before matching, so prefix-only deny rules can't be sidestepped. Quoted text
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
pk={"Read":["file_path"],"Edit":["file_path"],"Write":["file_path"],"NotebookEdit":["notebook_path"],"Grep":["path","glob"],"Glob":["path","pattern"],"Bash":["command"]}.get(t,list(i.keys())) if isinstance(d.get("tool_input",{}),dict) else ["v"]
print(" ".join(str(i.get(k,"")) for k in pk).replace("\r"," ").replace("\n"," "))
print(str(i.get("path") or "").replace("\r"," ").replace("\n"," ") if t in ("Grep","Glob") else "")
print(str(d.get("cwd") or "").replace("\r"," ").replace("\n"," "))
def f(v):
    if isinstance(v,dict):
        for x in v.values(): f(x)
    elif isinstance(v,list):
        for x in v: f(x)
    else: print(v)
f(i)' 2>/dev/null)" || { echo "guard: unreadable hook input, failing closed" >&2; exit 2; }
parsed="$(printf '%s' "$parsed" | tr -d '\015')"   # python on Windows prints CRLF
# guard3: line 3 = the Grep/Glob root (empty when missing), line 4 = the session folder, the raw values start at line 5.
tool="$(sed -n 1p <<<"$parsed")"; paths="$(sed -n 2p <<<"$parsed")"; root="$(sed -n 3p <<<"$parsed")"; cwd="$(sed -n 4p <<<"$parsed")"; raw="$(tail -n +5 <<<"$parsed")"
raw="$(tr '\\' '/' <<<"$raw")"; paths="$(tr '\\' '/' <<<"$paths")"; root="$(tr '\\' '/' <<<"$root")"; cwd="$(tr '\\' '/' <<<"$cwd")"
low="${raw,,}"; plow="${paths,,}"
# guard3: deny "reason" ["safe form"]. Exit code stays 2; the second text only names the designed route for next time.
deny() { echo "guard: blocked - $1. ${2:+Safe form for next time: $2. }Do not work around it; say so in the digest and continue elsewhere." >&2; exit 2; }
has() { [[ $g =~ $1 ]]; }

# 1. Paths nobody may touch. Shell tools: the whole command text; file tools: the path fields only.
shell_tool='^(Bash|PowerShell|mcp__terminal__run_in_terminal)$'   # the terminal tool types PowerShell lines: shell text (harden1)
if [[ $tool =~ $shell_tool ]]; then scan="$low"; else scan="$plow"; fi
[[ $scan =~ thumby-lines|tvmem|phone-log|privacy-names ]] && deny "private area (thumby-lines, tvmem, phone logs, privacy list)" "the Read, Grep or Glob tool on repo paths; do not search for these words in shell text"

# 2. Protected files: hooks, settings, markers, .git. Edit/Write tools (by path), or Bash with a write verb.
prot='e:/ai/claude\.md|\.git/|tools/githooks|tools/claude-hooks|\.claude/|settings(\.local)?\.json|verify-pass'
planf='^[a-z]:/users/[^/]+/\.claude/plans/[a-z0-9._-]+\.md$'   # Claude Code's own plan files, which plan mode writes (harden1)
memf='^[a-z]:/users/[^/]+/\.claude/projects/e--ai-m17-scoping/memory/[a-z0-9_-][a-z0-9._-]*\.md$'   # this project's auto-memory files, file tools only (owner, Dec 4: memfix)
if [[ $tool =~ ^(Write|Edit|NotebookEdit)$ ]] && [[ $plow =~ $prot ]] && ! [[ $plow =~ $planf ]] && ! [[ $plow =~ $memf ]]; then deny "protocol file (owner edits it by hand)"; fi

# guard3: Grep and Glob must not be rooted above a private folder. Denied: a drive root, E:/AI, E:/AI/backups (also the
# /e/ and /mnt/e/ spellings), a root with `..`, and a missing root when the session folder is one of those (the search
# then starts in the session folder). A Glob with no root and an absolute pattern counts as rooted at the pattern's
# fixed prefix (cut at the first * ? [ or {).
if [[ $tool =~ ^(Grep|Glob)$ ]]; then
  r="${root,,}"
  if [ -z "${r// /}" ] && [ "$tool" = Glob ]; then
    pat="${plow# }"; [[ $pat =~ ^([a-z]:/|/) ]] && r="${pat%%[*?\[\{]*}"
  fi
  [ -n "${r// /}" ] || r="${cwd,,}"
  [ "$r" = . ] && r="${cwd,,}"
  while [[ $r == */ || $r == */. ]]; do r="${r%/.}"; r="${r%/}"; done
  [[ $r == "" && -n "$root$cwd" ]] && r="/"
  bad_root='^([a-z]:|/|/[a-z]|/mnt/[a-z]|e:/ai|e:/ai/backups|/e/ai|/e/ai/backups|/mnt/e/ai|/mnt/e/ai/backups)$'
  { [[ $r =~ $bad_root ]] || [[ $r =~ (^|/)\.\.(/|$) ]]; } && deny "Grep or Glob rooted at a drive root, E:/AI, E:/AI/backups or with .. (it could return a private area)" "name one file, or a root inside a repo worktree or E:/AI/m17-scoping"
fi

[[ $tool =~ $shell_tool ]] || exit 0
# guard3: every bare `--flag` right after git is stripped (git --no-optional-locks tag x was not normalized before).
g="$(tr -s ' \t' ' ' <<<"$low" | sed -E 's/\bgit(\.exe)?( +(-c|--git-dir|--work-tree|--namespace)([ =]+("[^"]*"|[^ ]+))| +--no-pager| +-p| +--[a-z-]+(=[^ ]+)?)+/ git/g; s/\bgit(\.exe)? +/git /g')"
# note: -C is lowercased to -c above, so `git -C dir` is stripped by the same rule.
# Harmless redirects are not writes (harden1): to /dev/null (any fd, also &> and *>), fd copies (2>&1, >&2), and,
# outside Bash, to $null (in Bash $null is an ordinary variable). Any other > and the write verbs below still count.
# guard2: computed here, before the push check, so `git push origin m17 2>&1 | tail` reads its refs without "2>".
gw="$(sed -E 's#([0-9]|&|\*)?>>? *(/dev/null)([ ;&|)]|$)# \3#g; s#[0-9]?>&[0-9]([ ;&|)]|$)# \1#g' <<<"$g")"
[ "$tool" = Bash ] || gw="$(sed -E 's#([0-9]|&|\*)?>>? *(\$null)([ ;&|)]|$)# \3#g' <<<"$gw")"

# guard2: checked on both texts, so a flag written after `2>&1` (which $g's [^;&|] stops at) is still seen in $gw.
pf='(^|[ ;&|(])git push[^;&|]* (-f|--force[a-z-]*|--mirror|--delete|--prune|--tags|--all|-d)( |$)'
pr='git push[^;&|]* [+:][^ ]'
for t in "$g" "$gw"; do
  [[ $t =~ $pf ]] && deny "force/delete/tags push"
  [[ $t =~ $pr ]] && deny "forced or delete refspec"
done
# ownerroute (owner, 2026-12-07): main may take exactly m17's tip (m17:refs/heads/main); the repo pre-push hook then
# allows it only as a fast-forward to origin/m17's tip. Tags are pushed only by the release command below.
okref='^((feature/[a-z0-9._/-]+|m17|head)(:(refs/heads/)?(feature/[a-z0-9._/-]+|m17))?|m17:refs/heads/main)$'
while read -r seg; do
  set -f; set -- ${seg#git push}; set +f; args=()
  for a; do case "$a" in -*) ;; *) args+=("$a");; esac; done
  [ "${args[0]:-}" = origin ] && [ "${#args[@]}" -ge 2 ] || deny "git push must name origin and a branch" "git push origin m17 or git push origin feature/<name>"
  for a in "${args[@]:1}"; do [[ $a =~ $okref ]] || deny "push of '$a' (only m17, feature/* and m17:refs/heads/main; tags only through the release command)"; done
done < <(grep -oE 'git push[^;&|]*' <<<"$gw")

# guard3 (owner, 2026-12-08): tag and stash are checked per segment (the same loop as git config), so a read-only
# first command cannot carry a second one. Each `git tag` segment must start with -l, --list or -n; each `git stash`
# segment with list or show. A segment with $( or a backtick, or a second git, is denied; so are tag write flags
# (also next to -l; abbreviated long flags too, only a short list of read-only long flags passes) and stash --ou*.
nest='[$][(]|`'; again='(^|[^a-z0-9_.-])git( |$)'
tl='^git tag +(-l|--list|-n[0-9]*)([ )]|$)'
tw=' -[a-z]*[dfasmue]([^a-z]|$)'
tags_ok='^--(list|sort|format|contains|no-contains|merged|no-merged|points-at|column|no-column|color|no-color|ignore-case|omit-empty)$'
while read -r seg; do
  [[ $seg =~ $tl ]] || deny "git tag (owner only; the release command makes tags)" "git tag -l, git tag -l '<pattern>' or git tag -n; main gets the base tag from the list"
  [[ $seg =~ $nest ]] && deny "git tag segment with \$( or a backtick" "one plain git tag -l per command"
  [[ ${seg:3} =~ $again ]] && deny "git tag segment with a second git" "one plain git tag -l per command"
  [[ $seg =~ $tw ]] && deny "git tag with a write flag (-d -f -a -s -m -u -e)" "git tag -l only lists"
  while read -r lf; do [[ $lf =~ $tags_ok ]] || deny "git tag with the long flag $lf (only read-only list flags pass)" "git tag --list --sort=<key>"; done < <(grep -oE ' --[a-z-]+' <<<"$seg")
done < <(grep -oE 'git tag[^;&|]*' <<<"$g")
sl='^git stash +(list|show)([ )]|$)'
while read -r seg; do
  [[ $seg =~ $sl ]] || deny "git stash (only git stash list and git stash show are allowed)" "git stash list or git stash show"
  [[ $seg =~ $nest ]] && deny "git stash segment with \$( or a backtick" "one plain git stash list per command"
  [[ ${seg:3} =~ $again ]] && deny "git stash segment with a second git" "one plain git stash list per command"
  [[ $seg =~ --ou ]] && deny "git stash with --output (writes a file)" "git stash show -p"
done < <(grep -oE 'git stash[^;&|]*' <<<"$g")
has '(^|[ ;&|(])gh(\.exe)? +(release|repo +(edit|delete|rename)|secret|auth|ruleset|workflow|api|run +rerun)' && deny "gh release, settings, any gh api, run rerun (owner only)"
# hooksPath and GIT_CONFIG: any mention in a shell command is denied, reads included, on the raw text (before
# git options are stripped). Narrower patterns were defeated by quoting, escaping, aliases and indirection.
[[ $low =~ hookspath|core\.hooks|git_config ]] && deny "hooksPath or GIT_CONFIG in a shell command (owner only; reads too)"
# ownerroute (owner, 2026-12-07): the one release command main may run, on the owner's typed word (CLAUDE.md):
# Bash only, the whole command and nothing else (no chaining, no newline), from the main checkout, a tag like m17.6,
# notes in double quotes without quotes, $, backticks or slashes, and --yes. Any other mention stays denied.
cmd="$(tr -s ' \t' ' ' <<<"$plow")"
relok='^ ?(cd e:/ai/game-controller-m17 && )?bash tools/release\.sh [mv][0-9]+(\.[0-9]+)* "[^"$`/]*" --yes ?$'
if ! { [ "$tool" = Bash ] && [[ $cmd =~ $relok ]]; }; then
  has 'release\.sh|thumb-release|codemagic|testflight|fastlane' && deny "release or build path (owner only)" "the Grep tool for a search; leave the release to the owner"
fi
has 'check_[a-z_]*=|machine_lock_skip' && has 'mark-verified|check\.sh|git push' && deny "CHECK_* or MACHINE_LOCK_SKIP set on a check, mark-verified or push (narrows the gate)"
# guard3: tested on the raw text too, because stripping every bare --flag after git no longer leaves `git --no-verify` in $g.
{ has '--no-verify|--no-gpg-sign|hookspath|core\.hooks|husky|git_dir=|--no-hooks' || [[ $low =~ --no-verify|--no-gpg-sign|husky|git_dir=|--no-hooks ]]; } && deny "bypass of hooks"
# git config: every `git config` segment must start with a read flag (--get*, --list, -l); anything else is denied.
rd='^git config +(--get[a-z-]*|--list|-l)( |$)'
while read -r seg; do [[ $seg =~ $rd ]] || deny "git config write (owner only)"; done < <(grep -oE 'git config[^;&|]*' <<<"$g")
# guard3: `stash` is no longer in this list; it has its own per-segment rule above.
has 'git +(reset +--hard|clean|rebase|filter-[a-z]+|gc|prune|update-ref|reflog +(expire|delete)|worktree +(remove|prune|move|repair)|branch +(-[a-z]*d|--delete|-m|-[a-z]*f)|checkout +(-f|--force|--|\.)|restore +(\.|--source)|switch +(-f|--force|--discard)|add +(-[a-z]*a|--all|-u|--update|\.( |$)|\*|-f|--force)|commit[^;&|]* --amend)' && deny "destructive git (reset --hard, clean, stash, add -A, amend, branch -D, worktree remove...)" "git add <named files>; git checkout <sha> -- <files>; a new commit instead of an amend"
# guard2: `git mv` and `git rm` of tracked files inside a worktree are staged and undoable, so they are not a
# worktree delete or move. Feature worktrees only (game-controller-m17-<name>); their forced forms (quoted, abbreviated
# or last), and `git rm` of a whole tree, stay denied. Like every rule here these match across lines: fail closed.
gmv='(^|[ ;&|(])git (mv|rm)( |$)'
if [[ $g =~ $gmv ]]; then
  bp='ai/backups|game-controller-m[0-9]+([^0-9-]|$)|\.git( |/|$)'   # on the raw text: $g drops `git -C <dir>`
  [[ $low =~ $bp ]] && deny "git mv or git rm outside a feature worktree (main checkout, backup or .git)"
  has "git (mv|rm)[^;&|]* [\"']?(-[a-z]*f[a-z]*|--f[a-z-]*)[\"']?([ ;&|)]|\$)" && deny "forced git mv or git rm"
  has "git rm[^;&|]* [\"']?(\\.|\\./|\\*|/|:/[^ ;&|]*|:\\([^ ;&|]*)[\"']?([ ;&|)]|\$)" && deny "git rm of a whole tree"
fi
gm="$(sed -E 's/(^|[ ;&|(])git (mv|rm)( |$)/\1git-\2\3/g' <<<"$g")"
dl='(^|[ ;&|(])(rm|rmdir|del|erase|rd|remove-item|ri|mv|move-item|robocopy)( |$)|find [^;&|]*-delete'
[[ $gm =~ $dl ]] && has 'game-controller|ai/backups|\.git( |/|$)|worktree' && deny "delete or move of a worktree, backup or .git" "probe tests go in <package>/build/probe (gitignored, never deleted); scratch files go in the scratchpad"
wr='(>|tee |sed +-i|set-content|add-content|out-file|new-item|copy-item|remove-item|move-item|rename-item|(^|[ ;&|(])(cp|mv|rm|ln|chmod|touch|del|erase|ri|mi|rni|ren) )'
[[ $gw =~ $wr ]] && [[ $low =~ $prot ]] && deny "write to a protocol file or the verify marker (only tools/mark-verified.sh writes it)" "Read then Write for a copy; keep protected paths out of any command that writes"
exit 0
