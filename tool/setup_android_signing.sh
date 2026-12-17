#!/usr/bin/env bash
# Creates Brokercut's Android release signing key on YOUR computer and stores
# it as GitHub Actions secrets, so the Release workflow signs every APK and
# app bundle with it.
#
#   tool/setup_android_signing.sh                  # create key + set secrets
#   tool/setup_android_signing.sh --rebuild v1.0.0 # ...then re-sign a release
#
# Needs: keytool (any JDK; Android Studio ships one), openssl, and the GitHub
# CLI (`gh auth login` first, with admin access to the repository).
#
# Android only accepts an update signed with the same key as the installed
# app, so this key must last for the life of the app. The script refuses to
# overwrite an existing key. Back up the folder it creates (a password
# manager is ideal); if the key is lost, every user has to uninstall and
# reinstall to get updates.
set -euo pipefail
cd "$(dirname "$0")/.."

REPO="${BROKERCUT_REPO:-lobojoel2003/Brokercut}"
DIR="${BROKERCUT_SIGNING_DIR:-$HOME/brokercut-signing}"
ALIAS="brokercut"
REBUILD_TAG=""

while [ $# -gt 0 ]; do
  case "$1" in
    --rebuild) REBUILD_TAG="${2:?--rebuild needs a tag, e.g. v1.0.0}"; shift 2 ;;
    --dir) DIR="${2:?--dir needs a path}"; shift 2 ;;
    -h|--help) sed -n '2,17p' "$0"; exit 0 ;;
    *) echo "Unknown option: $1 (try --help)" >&2; exit 64 ;;
  esac
done

KEYSTORE="$DIR/brokercut-release.jks"
NOTES="$DIR/brokercut-signing-README.txt"

need() {
  command -v "$1" >/dev/null 2>&1 || { echo "Missing '$1'. $2" >&2; exit 1; }
}
need keytool "Install a JDK, or use the one in Android Studio (its jbr/bin folder)."
need openssl "Install OpenSSL."
need gh "Install the GitHub CLI from https://cli.github.com and run: gh auth login"
gh auth status >/dev/null 2>&1 || { echo "Run 'gh auth login' first." >&2; exit 1; }
gh repo view "$REPO" >/dev/null || { echo "Can't see $REPO with your gh login." >&2; exit 1; }

if [ -e "$KEYSTORE" ]; then
  echo "A key already exists at $KEYSTORE. Refusing to replace it." >&2
  echo "Replacing the key means everyone must reinstall to get updates. If that's" >&2
  echo "really what you want, move the folder away first and run this again." >&2
  exit 1
fi

umask 077
mkdir -p "$DIR"

# PKCS12 keystores use one password for the store and the key.
PASSWORD="$(openssl rand -base64 48 | tr -d '/+=\n' | cut -c1-32)"

echo "Creating a 4096-bit RSA release key in $KEYSTORE ..."
keytool -genkeypair \
  -keystore "$KEYSTORE" -storetype PKCS12 \
  -alias "$ALIAS" -keyalg RSA -keysize 4096 -validity 10000 \
  -storepass "$PASSWORD" -keypass "$PASSWORD" \
  -dname "CN=Brokercut, O=Brokercut, C=US" >/dev/null

# Fingerprint in the form the release notes show (lowercase hex, no colons).
SHA256="$(keytool -list -v -keystore "$KEYSTORE" -storepass "$PASSWORD" -alias "$ALIAS" \
  | awk -F': ' '/SHA256:/ { print $2; exit }' | tr -d ':' | tr 'A-F' 'a-f')"

cat > "$NOTES" <<EOF
Brokercut Android release signing key
Created: $(date -u +%Y-%m-%dT%H:%M:%SZ)

Keystore:          $KEYSTORE
Keystore type:     PKCS12
Key alias:         $ALIAS
Password:          $PASSWORD   (same for keystore and key)
SHA-256 cert:      $SHA256
                   (each GitHub release lists this; it must always match)

Keep this folder backed up somewhere safe and private (a password manager
is ideal). Android only installs updates signed with this same key.

GitHub Actions secrets in $REPO:
  ANDROID_KEYSTORE_BASE64, ANDROID_KEYSTORE_PASSWORD,
  ANDROID_KEY_ALIAS, ANDROID_KEY_PASSWORD
EOF

echo "Storing the key as GitHub Actions secrets in $REPO ..."
openssl base64 -A -in "$KEYSTORE" | gh secret set ANDROID_KEYSTORE_BASE64 --repo "$REPO"
printf '%s' "$PASSWORD" | gh secret set ANDROID_KEYSTORE_PASSWORD --repo "$REPO"
printf '%s' "$ALIAS" | gh secret set ANDROID_KEY_ALIAS --repo "$REPO"
printf '%s' "$PASSWORD" | gh secret set ANDROID_KEY_PASSWORD --repo "$REPO"

# Local signed builds (android/key.properties is git-ignored).
cat > android/key.properties <<EOF
storeFile=$KEYSTORE
storePassword=$PASSWORD
keyAlias=$ALIAS
keyPassword=$PASSWORD
EOF

unset PASSWORD
echo
echo "Done."
echo "  Key:        $KEYSTORE"
echo "  Details:    $NOTES (contains the password)"
echo "  SHA-256:    $SHA256"
echo "  Local builds now sign with it via android/key.properties."
echo
echo "Back up $DIR now. Losing it means users can't receive updates."

if [ -n "$REBUILD_TAG" ]; then
  echo
  echo "Re-running the Release workflow for $REBUILD_TAG ..."
  gh workflow run release.yml --repo "$REPO" -f tag="$REBUILD_TAG"
  echo "Follow it with: gh run watch --repo $REPO"
else
  echo "To re-sign an existing release: gh workflow run release.yml --repo $REPO -f tag=v1.0.0"
fi
