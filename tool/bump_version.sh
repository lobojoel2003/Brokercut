#!/usr/bin/env bash
# Bumps the app version in pubspec.yaml and opens a CHANGELOG section.
#
#   tool/bump_version.sh patch|minor|major   # 1.0.0+1 -> 1.0.1+2
#   tool/bump_version.sh 2.0.0               # explicit version, build + 1
#
# The build number (after +) always increases by one: it is the Android
# versionCode and iOS CFBundleVersion, which stores require to grow.
set -euo pipefail
cd "$(dirname "$0")/.."

line="$(grep -E '^version: ' pubspec.yaml | head -n 1)"
full="${line#version: }"
name="${full%%+*}"
build="${full##*+}"
IFS=. read -r major minor patch <<< "${name%%-*}"

case "${1:-}" in
  major) next="$((major + 1)).0.0" ;;
  minor) next="$major.$((minor + 1)).0" ;;
  patch) next="$major.$minor.$((patch + 1))" ;;
  [0-9]*) next="$1" ;;
  *) echo "usage: $0 patch|minor|major|X.Y.Z" >&2; exit 64 ;;
esac
next_build="$((build + 1))"

sed -i.bak -E "s/^version: .*/version: ${next}+${next_build}/" pubspec.yaml && rm pubspec.yaml.bak

if ! grep -q "^## \[$next\]" CHANGELOG.md; then
  # Notes collected under [Unreleased] become the new version's notes.
  today="$(date +%Y-%m-%d)"
  awk -v v="$next" -v d="$today" '
    /^## \[Unreleased\]/ && !done { print; print ""; print "## [" v "] - " d; done = 1; next }
    { print }
  ' CHANGELOG.md > CHANGELOG.md.tmp && mv CHANGELOG.md.tmp CHANGELOG.md
  printf '[%s]: https://github.com/lobojoel2003/Brokercut/releases/tag/v%s\n' "$next" "$next" >> CHANGELOG.md
  sed -i.bak -E "s#^(\[Unreleased\]: .*/compare/)v.*(\.\.\.HEAD)#\1v${next}\2#" CHANGELOG.md && rm CHANGELOG.md.bak
fi

echo "Version: $full -> ${next}+${next_build}"
echo "Next: fill in CHANGELOG.md, commit, then tag:"
echo "  git tag -a v${next} -m \"Brokercut ${next}\" && git push origin v${next}"
