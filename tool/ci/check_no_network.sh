#!/usr/bin/env bash
# Fails if an APK requests network access. Brokercut promises that load and
# pay data never leave the phone; the release manifest strips INTERNET and
# ACCESS_NETWORK_STATE, and this check keeps a dependency from adding them
# back unnoticed.
#
#   tool/ci/check_no_network.sh build/app/outputs/flutter-apk/app-release.apk
set -euo pipefail

aapt2="$(ls -d "${ANDROID_HOME:-$ANDROID_SDK_ROOT}"/build-tools/*/aapt2 | sort -V | tail -n 1)"
status=0
for apk in "$@"; do
  perms="$("$aapt2" dump permissions "$apk")"
  echo "Permissions in $(basename "$apk"):"
  echo "$perms" | sed 's/^/  /'
  if echo "$perms" | grep -E -q 'android\.permission\.(INTERNET|ACCESS_NETWORK_STATE)'; then
    echo "::error title=Network permission in $(basename "$apk")::The release APK requests network access. Brokercut must work fully offline."
    status=1
  fi
done
exit "$status"
