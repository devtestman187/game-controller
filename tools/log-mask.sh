#!/usr/bin/env bash
# m17 kit1 f5 (owner Q22 A): masks the lines the runner writes into run.log and STOP.md, both committed. A worktree name
# (flash-<digit>...), a log file name (flash-<name>.log) and any token that starts with a slash, a tilde, a backslash or a
# drive letter become [masked]. Other lines pass unchanged, and the flash-<job>.log placeholders are kept.
# The path rules are tools/proc-mask.sh's, with backslashes too.
#
#   printf '%s\n' "$line" | bash tools/log-mask.sh
sed -E 's#flash-[0-9][A-Za-z0-9._-]*#[masked]#g
s#flash-[A-Za-z0-9._-]*\.log#[masked]#g
s#(^|[[:space:]"(])[/~\\][^[:space:]]*#\1[masked]#g
s#(^|[[:space:]"(])[A-Za-z]:[^[:space:]]*#\1[masked]#g'
