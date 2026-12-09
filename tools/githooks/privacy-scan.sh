#!/usr/bin/env bash
# tools/githooks/privacy-scan.sh - reads ADDED text on stdin; prints hits, exit 1 if any.
# Personal names live in an untracked list (never in the repo): $PRIVACY_NAMES or <git-common-dir>/privacy-names.txt.
# Known-safe lines: tools/githooks/privacy-allow.txt (fixed strings, one per line).
# Paths tools/githooks/ and tools/claude-hooks/ are exempt: the callers (pre-commit, pre-push) leave them out of the diff they feed in.
here="$(cd "$(dirname "$0")" && pwd)"
names="${PRIVACY_NAMES:-$(git rev-parse --git-common-dir 2>/dev/null)/privacy-names.txt}"
re='[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}'                  # email
re="$re"'|[A-Za-z]:[\/]+(Users|AI)[\/]|/Users/[A-Za-z]|(^|[^A-Za-z0-9_.-])/home/[a-z]'                  # home paths
re="$re"'|pairing[ _-]?code[^A-Za-z0-9]{0,5}[A-Z0-9]{4,}'                              # pairing codes
re="$re"'|flash-[0-9]{8}|tvmem/|phone-log'                                              # run-specific logs, ids
re="$re"'|\$[0-9]+\.[0-9]{2}|\$[0-9]{2,}|\$[0-9]{1,3}(,[0-9]{3})+|[0-9]+(\.[0-9]+)? ?(USD|dollars)'  # costs; shell $0 $1 ${1} do not match
re="$re"'|ghp_[A-Za-z0-9]{20,}|AKIA[0-9A-Z]{16}|sk-ant-|-----BEGIN [A-Z ]*PRIVATE KEY'  # secrets
txt="$(cat)"
allow="$(mktemp)"   # allow file minus blank, whitespace-only and # comment lines (an empty pattern would match every line)
[ ! -f "$here/privacy-allow.txt" ] || grep -vE '^[[:space:]]*(#|$)' "$here/privacy-allow.txt" | tr -d '\r' > "$allow"
hits="$(printf '%s
' "$txt" | grep -nE "$re" | grep -v 'users\.noreply\.github\.com' | { if [ -s "$allow" ]; then grep -vFf "$allow"; else cat; fi; })"
rm -f "$allow"
# A missing or empty names list warns (harden1); it used to skip the names check in silence.
if [ -s "$names" ]; then hits="$hits$(printf '%s\n' "$txt" | grep -niFf "$names")"
else echo "privacy-scan: warning: the private-names list is missing or empty, so personal names were not checked" >&2; fi
if [ -n "$hits" ]; then echo "privacy-scan: possible private text in added lines:" >&2; printf '%s\n' "$hits" | head -20 >&2; exit 1; fi
exit 0
