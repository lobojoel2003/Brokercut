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
run the **Release** workflow by hand from the Actions tab and enter the tag.

## Android signing

Android only lets an app update over another copy signed with the same key,
so releases should always be signed with one long-lived release key. Until
one is configured, the workflow signs with a throwaway debug key and says so
in the release notes.

Create a key once and keep it somewhere safe (a password manager), because a
lost key means users must uninstall to update:

```bash
keytool -genkeypair -v -keystore brokercut-release.jks -alias brokercut -keyalg RSA -keysize 4096 -validity 10000
```

Then add these repository secrets under *Settings → Secrets and variables →
Actions*:

| Secret | Value |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | `base64 -w0 brokercut-release.jks` |
| `ANDROID_KEYSTORE_PASSWORD` | The keystore password |
| `ANDROID_KEY_ALIAS` | `brokercut` |
| `ANDROID_KEY_PASSWORD` | The key password (if different from the keystore's) |

For local signed builds, create `android/key.properties` (it is git-ignored):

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
