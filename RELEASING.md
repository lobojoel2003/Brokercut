# Releasing Brokercut

Releases are built and published by GitHub Actions when a version tag is
pushed. Nothing is built on a laptop.

## Version numbers

`pubspec.yaml` holds the version as `NAME+BUILD`, for example `1.2.0+7`.

- **NAME** follows [Semantic Versioning](https://semver.org): bump the
  **major** version for changes that break backups or drop features, the
  **minor** version for new features, and the **patch** version for fixes.
  A pre-release looks like `1.3.0-beta.1` and is published as a GitHub
  pre-release.
- **BUILD** goes up by one with every release, whatever the name does. It
  becomes the Android `versionCode` and the iOS `CFBundleVersion`, and stores
  reject a build number that doesn't increase. Per-ABI APKs add 1000 times
  the ABI number to it (arm64-v8a is 2, so `1.2.0+7` becomes `2007`), which
  means a phone should keep installing the same kind of APK it started with.

The git tag is `v` plus NAME: `v1.2.0`.

## Cutting a release

1. Make sure `main` is green in CI.
2. Bump the version. This moves everything under `## [Unreleased]` in
   `CHANGELOG.md` into a new section and raises the build number:

   ```bash
   tool/bump_version.sh minor
   ```

   Use `patch`, `minor`, `major`, or an explicit version such as `2.0.0-beta.1`.
3. Review `CHANGELOG.md`, then commit:

   ```bash
   git commit -am "Release 1.2.0"
   ```

4. Tag and push:

   ```bash
   git tag -a v1.2.0 -m "Brokercut 1.2.0"
   ```

   ```bash
   git push origin main v1.2.0
   ```

The **Release** workflow then:

1. checks the tag matches `pubspec.yaml` and that `CHANGELOG.md` has a
   section for it, and runs the analyzer and tests;
2. builds per-ABI APKs, a universal APK and an Android App Bundle, and checks
   that none of them requests network access;
3. builds the iOS app without code signing and wraps it in an unsigned IPA;
4. publishes a GitHub release named "Brokercut 1.2.0" with the changelog
   section as notes, a table of downloads and `SHA256SUMS.txt`.

To rebuild an existing tag (for example after adding the signing secrets),
run the **Release** workflow by hand from the Actions tab and enter the tag,
or run `gh workflow run release.yml -f tag=v1.0.0`. The existing release's
files and notes are replaced.

## Android signing

Android only lets an app update over another copy signed with the same key,
so releases must always be signed with one long-lived release key. Until one
is configured, the workflow signs with a throwaway debug key and says so in
the release notes.

### One-time setup

Run this on your own computer, not on a shared or cloud machine. It needs
`keytool` (from any JDK; Android Studio includes one), `openssl`, and the
[GitHub CLI](https://cli.github.com) logged in with `gh auth login`:

```bash
tool/setup_android_signing.sh --rebuild v1.0.0
```

The script:

1. creates a 4096-bit RSA key in `~/brokercut-signing/` with a random
   password, and refuses to overwrite a key that already exists;
2. writes `~/brokercut-signing/brokercut-signing-README.txt` with the alias,
   password and certificate fingerprint;
3. stores the four repository secrets below with `gh secret set`;
4. writes `android/key.properties` (git-ignored) so local release builds are
   signed too;
5. with `--rebuild <tag>`, re-runs the Release workflow so that release's
   Android files are re-signed with the new key.

**Back up `~/brokercut-signing/` right away**, ideally in a password manager.
If the key is lost, nobody can install an update over their copy of the app.

Every release's notes list the signing certificate's SHA-256 fingerprint;
it must always match the one in the README file the script wrote.

| Secret | Value |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | The keystore file, base64-encoded |
| `ANDROID_KEYSTORE_PASSWORD` | The keystore password |
| `ANDROID_KEY_ALIAS` | `brokercut` |
| `ANDROID_KEY_PASSWORD` | The key password (the same for PKCS12 keystores) |

### Doing it by hand

```bash
keytool -genkeypair -v -keystore brokercut-release.jks -storetype PKCS12 -alias brokercut -keyalg RSA -keysize 4096 -validity 10000
```

Add the secrets above under *Settings → Secrets and variables → Actions*
(`openssl base64 -A -in brokercut-release.jks` gives the base64 value), and
for local signed builds create `android/key.properties`:

```properties
storeFile=/absolute/path/to/brokercut-release.jks
storePassword=...
keyAlias=brokercut
keyPassword=...
```

## iOS

The IPA attached to each release is unsigned. To ship through TestFlight or
the App Store, open `ios/Runner.xcworkspace` in Xcode, choose your team under
*Signing & Capabilities*, run `ios/download_mlkit_bundles.sh`, then
`flutter build ipa`.
