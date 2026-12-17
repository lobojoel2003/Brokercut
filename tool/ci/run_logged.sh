#!/usr/bin/env bash
# Runs a command, streaming its output, and on failure turns the last lines of
# that output into a GitHub Actions error annotation so the cause shows up on
# the pull request and in the run summary without opening the full log.
#
#   tool/ci/run_logged.sh "Build APK" flutter build apk --release
set -uo pipefail

title="$1"
shift
log="$(mktemp)"
"$@" 2>&1 | tee "$log"
status=${PIPESTATUS[0]}
if [ "$status" -ne 0 ]; then
  # Prefer lines that look like errors; fall back to the tail of the log.
  summary="$(grep -E -i '(error|exception|failed|FAILURE|What went wrong|Could not|undefined|not found)' "$log" | tail -n 40)"
  [ -z "$summary" ] && summary="$(tail -n 40 "$log")"
  summary="${summary//'%'/'%25'}"
  summary="${summary//$'\r'/}"
  summary="${summary//$'\n'/'%0A'}"
  echo "::error title=${title} failed (exit ${status})::${summary}"
  {
    echo "### ❌ ${title} failed (exit ${status})"
    echo '```'
    tail -n 80 "$log"
    echo '```'
  } >> "${GITHUB_STEP_SUMMARY:-/dev/null}"
fi
rm -f "$log"
exit "$status"
