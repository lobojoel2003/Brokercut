# Changelog

All notable changes to Brokercut are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and Brokercut uses
[Semantic Versioning](https://semver.org/spec/v2.0.0.html). Each release also
has a build number (the `+N` in `pubspec.yaml`) that only ever goes up; it is
the Android `versionCode` and the iOS `CFBundleVersion`.

## [Unreleased]

### Added

- `tool/setup_android_signing.sh` creates the Android release key on your own
  computer, stores it as GitHub Actions secrets and can re-sign a release.
- Release notes list the Android signing certificate's SHA-256 fingerprint,
  and the release workflow verifies every APK signature.

## [1.0.0] - 2026-12-17

The first release.

### Added

- **Loads.** Log brokered loads with broker, MC number, lane, dates, linehaul,
  extras (fuel, detention, lumper, layover, extra stops, TONU, driver assist,
  tarp), miles, weight, equipment and commodity. Loads are grouped by month
  with a running total and the carrier/broker split.
- **Rate confirmation scanning.** Snap a photo, pick a screenshot or import a
  PDF and the load fills itself in. Text is read on the phone with Google ML
  Kit; PDFs use their text layer and fall back to OCR for scans. Fields the
  parser is unsure about are highlighted for review. Layout templates are
  JSON files under `assets/ratecon_templates/`.
- **Records requests.** One tap emails the broker a polite letter citing
  49 CFR 371.3 and starts a five-business-day clock, the window in FMCSA's
  December 2026 supplemental proposal. Weekends and federal holidays are
  skipped. Preview, edit, share or copy any letter.
- **Follow-ups and waiver replies.** Overdue requests get a follow-up letter;
  brokers who cite a contract waiver get a reply asking for the clause.
- **Versioned letter templates** in `assets/letters/`. Each request records
  the template version it was sent with, and older versions can be pinned.
- **Broker records.** Log what the broker's record shows (shipper paid,
  broker compensation, date paid) and see the broker's share instantly.
- **Insights.** Overall broker share, a six-month chart, share by lane with
  shipper and carrier rate per mile, and the biggest cuts.
- **Broker scorecard.** A to F grades for how brokers handle records
  requests: who answers on time, who stalls and who asks for a waiver.
- **Your data, your phone.** Local SQLite storage, no account, no analytics.
  Android release builds carry no internet permission at all and opt out of
  cloud backup. JSON backup and restore, CSV export and erase-all.
- Sample data for exploring the app, light and dark themes, and a welcome
  screen that sets up the carrier profile used to sign letters.
- CI for formatting, analysis, tests and Android/iOS builds, and a release
  workflow that publishes APKs, an app bundle and an unsigned IPA.

[Unreleased]: https://github.com/lobojoel2003/Brokercut/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/lobojoel2003/Brokercut/releases/tag/v1.0.0
