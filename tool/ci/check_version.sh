#!/usr/bin/env bash
# Checks that a release tag matches pubspec.yaml and CHANGELOG.md, and prints
# version=, build= and prerelease= lines for $GITHUB_OUTPUT.
#
#   tool/ci/check_version.sh v1.2.0
set -euo pipefail

tag="$1"
tag_version="${tag#v}"
line="$(grep -E '^version: ' pubspec.yaml | head -n 1)"
full="${line#version: }"
name="${full%%+*}"
build="${full##*+}"

if ! [[ "$full" =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.]+)?\+[0-9]+$ ]]; then
  echo "::error title=Bad version::pubspec.yaml version '$full' must look like 1.2.3+45"
  exit 1
fi
if [ "$name" != "$tag_version" ]; then
  echo "::error title=Version mismatch::Tag $tag does not match pubspec.yaml version $name"
  exit 1
fi
if ! grep -q "^## \[$name\]" CHANGELOG.md; then
  echo "::error title=Missing changelog::CHANGELOG.md has no '## [$name]' section"
  exit 1
fi
prerelease=false
[[ "$name" == *-* ]] && prerelease=true
echo "version=$name"
echo "build=$build"
echo "prerelease=$prerelease"
