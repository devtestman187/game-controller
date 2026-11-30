#!/usr/bin/env bash
# Uploads debug files (Dart split symbols, PDBs) to Sentry, and fails loudly when it cannot:
# the release workflow calls it with no continue-on-error, so a lost upload fails the job.
#
#   bash tools/sentry-upload.sh <project> <path>...
#
# Env: SENTRY_AUTH_TOKEN (required; never printed), SENTRY_CLI (default sentry-cli),
# SENTRY_ORG (default thumbparty). Paths that do not exist are skipped. The count is the
# regular files under the rest, and zero files is a failure, since an empty upload hides
# a broken build. Prints `upload ok <project> <N> files`, or `upload FAILED <project>...`
# and exits 1.
set -euo pipefail

if [ "$#" -lt 2 ]; then
  echo "usage: bash tools/sentry-upload.sh <project> <path>..." >&2
  exit 1
fi
project="$1"
shift

if [ -z "${SENTRY_AUTH_TOKEN:-}" ]; then
  echo "upload FAILED $project: no token"
  exit 1
fi

cli="${SENTRY_CLI:-sentry-cli}"
org="${SENTRY_ORG:-thumbparty}"

existing=()
files=0
for path in "$@"; do
  if [ -e "$path" ]; then
    existing+=("$path")
    n="$(find "$path" -type f | wc -l)" || { echo "upload FAILED $project: could not count files"; exit 1; }
    files=$((files + n))
  fi
done

if [ "$files" -eq 0 ]; then
  echo "upload FAILED $project: 0 files"
  exit 1
fi

if ! "$cli" debug-files upload --wait --org "$org" --project "$project" "${existing[@]}"; then
  echo "upload FAILED $project"
  exit 1
fi
echo "upload ok $project $files files"
