#!/usr/bin/env bash
# Downloads the ML Kit Latin text-recognition model bundle that the iOS build
# copies into the app. Swift Package Manager can't ship it inside the ML Kit
# frameworks, and it is Google's binary, so it isn't committed here.
#
# Run once after cloning, before building for iOS:
#
#   ios/download_mlkit_bundles.sh
#
# The version must match the google-mlkit-swiftpm version that
# google_mlkit_text_recognition depends on (see its ios/.../Package.swift).
set -euo pipefail

VERSION="${1:-9.0.3}"
BUNDLE="LatinOCRResources.bundle"
DEST="$(cd "$(dirname "$0")" && pwd)/mlkit_bundles"
URL="https://github.com/d-date/google-mlkit-swiftpm/releases/download/${VERSION}/${BUNDLE}.zip"

mkdir -p "$DEST"
if [ -d "$DEST/$BUNDLE" ] && [ -f "$DEST/.version" ] && [ "$(cat "$DEST/.version")" = "$VERSION" ]; then
  echo "$BUNDLE $VERSION already present."
  exit 0
fi

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
echo "Downloading $BUNDLE $VERSION ..."
curl -fsSL --retry 3 -o "$TMP/$BUNDLE.zip" "$URL"
rm -rf "${DEST:?}/$BUNDLE"
unzip -q -o "$TMP/$BUNDLE.zip" -d "$DEST"
echo "$VERSION" > "$DEST/.version"
echo "Installed $DEST/$BUNDLE"
