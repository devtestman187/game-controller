#!/usr/bin/env bash
# tune4 K-e: masks the proc-sweep lines before the runner writes them to run.log, which is committed (owner Q12: flash-*
# worktree names count as log file names). An ORPHAN or OLD line keeps kind, pid, name and age and loses its command line;
# any other line has its flash-* names and its slash, tilde or drive-letter paths replaced by [masked].
#
#   bash tools/proc-sweep.sh < /dev/null 2>&1 | bash tools/proc-mask.sh
sed -E '/^(ORPHAN|OLD) /!s#flash-[A-Za-z0-9._-]+#[masked]#g
/^(ORPHAN|OLD) /!s#(^|[[:space:]"(])[/~][^[:space:]]*#\1[masked]#g
/^(ORPHAN|OLD) /!s#(^|[[:space:]"(])[A-Za-z]:[^[:space:]]*#\1[masked]#g
/^(ORPHAN|OLD) /s#^(([^ ]+ ){3}[^ ]+).*$#\1 [masked]#'
