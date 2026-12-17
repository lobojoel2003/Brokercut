#!/usr/bin/env bash
# Prints the CHANGELOG.md section for a version (without its heading).
#
#   tool/ci/release_notes.sh 1.0.0
set -euo pipefail

version="${1#v}"
awk -v v="$version" '
  /^## \[/ {
    if (found) exit
    if (index($0, "## [" v "]") == 1) { found = 1; next }
  }
  /^\[[^]]+\]: / { if (found) exit }
  found { print }
' CHANGELOG.md | sed -e '/./,$!d' | sed -e :a -e '/^\n*$/{$d;N;ba' -e '}'
