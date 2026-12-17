#!/usr/bin/env bash
# Wraps the unsigned Runner.app from `flutter build ios --no-codesign` into an
# .ipa. It must be signed (for example with your own Apple ID in Sideloadly or
# AltStore, or by Xcode) before it can be installed.
#
#   tool/ci/package_ipa.sh build/brokercut-1.0.0-ios-unsigned.ipa
set -euo pipefail

out="$1"
app="build/ios/iphoneos/Runner.app"
[ -d "$app" ] || { echo "::error::$app not found; run flutter build ios first"; exit 1; }
work="$(mktemp -d)"
mkdir -p "$work/Payload"
cp -R "$app" "$work/Payload/"
mkdir -p "$(dirname "$out")"
out_abs="$(cd "$(dirname "$out")" && pwd)/$(basename "$out")"
(cd "$work" && zip -qry "$out_abs" Payload)
rm -rf "$work"
echo "Wrote $out"
