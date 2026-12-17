<p align="center">
  <img src="docs/images/banner.png" alt="Brokercut: see what your broker kept" width="100%">
</p>

<p align="center">
  <a href="https://github.com/lobojoel2003/Brokercut/actions/workflows/ci.yml"><img alt="CI" src="https://github.com/lobojoel2003/Brokercut/actions/workflows/ci.yml/badge.svg"></a>
  <a href="https://github.com/lobojoel2003/Brokercut/releases/latest"><img alt="Latest release" src="https://img.shields.io/github/v/release/lobojoel2003/Brokercut?sort=semver&color=FFB21E"></a>
  <a href="LICENSE"><img alt="License: GPL v3" src="https://img.shields.io/badge/license-GPLv3-15171C"></a>
  <img alt="Flutter 3.50" src="https://img.shields.io/badge/Flutter-3.50-02569B?logo=flutter">
  <img alt="Android and iOS" src="https://img.shields.io/badge/platforms-Android%20%7C%20iOS-FF5B3A">
</p>

**Brokercut is a free, open-source phone app that shows owner-operators and
small fleets how much of the shipper's money the broker kept.** Snap a rate
confirmation and the load fills itself in. One tap sends the broker a polite
request for its record of the load under federal rule
[49 CFR 371.3](https://www.ecfr.gov/current/title-49/subtitle-B/chapter-III/subchapter-B/part-371/subpart-A/section-371.3).
When the record arrives, Brokercut shows the broker's share per load and per
lane, and a scorecard of which brokers answer, which stall and which ask you
to waive your rights.

Everything stays on your phone. There is no account, no cloud and no
analytics.

[**Download the latest release**](https://github.com/lobojoel2003/Brokercut/releases/latest) ·
[How it works](#how-it-works) ·
[Privacy](#privacy) ·
[Build from source](#build-from-source) ·
[Contributing](CONTRIBUTING.md)

---

## Why Brokercut

Owner-operators and small fleets haul loads arranged by freight brokers. The
broker keeps the gap between what the shipper pays and what the truck is
paid, and the truck usually never sees the first number.

The law already gives carriers a way to find out. **49 CFR 371.3(c)** says
each party to a brokered transaction has the right to review the broker's
record of it, and **371.3(a)** says that record shows the compensation the
broker received and any freight charges it collected. Carriers say brokers
avoid this with contract waivers or plain refusals.

That may be changing:

- On **December 9, 2026** FMCSA proposed a supplemental rule that would make
  brokers keep these records electronically, itemized per shipment, and
  disclose them **within five business days** of a request. Comments close
  **February 8, 2027**.
  ([USDOT announcement](https://www.transportation.gov/briefing-room/trumps-transportation-department-moves-combat-trucking-fraud-increased-freight-0),
  [proposed rule](https://public-inspection.federalregister.gov/2026-25048.pdf))
- The 2024 version of the proposal drew **6,971** submissions.
- [FreightWaves](https://www.freightwaves.com/news/fmcsa-says-the-broker-transparency-proposal-is-coming-this-month-it-could-be-the-most-important-rule-for-owner-operators-in-years-or-it-could-change-almost-nothing)
  says the existing rule has gone "largely unenforced for four decades" and
  cites a survey in which 79% of carriers believed transparency could raise
  their rates.

We found no tool, paid or free, that sends a 371.3 request and tracks the
answer. The nearest open-source projects are rate-per-mile calculators.
Brokercut gives a small carrier one place to log loads, request records and
see what the broker kept.

## How it works

| 1. Snap the rate con | 2. Request the records | 3. See the cut |
| :---: | :---: | :---: |
| <img src="docs/images/screenshots/small/03-scan-review.png" width="250" alt="A scanned rate confirmation with fields filled in"> | <img src="docs/images/screenshots/small/05-records-request.png" width="250" alt="A records request letter citing 49 CFR 371.3"> | <img src="docs/images/screenshots/small/04-load-detail.png" width="250" alt="A load showing what the shipper paid and what the broker kept"> |
| Take a photo or import the PDF. Broker, MC number, lane, dates, rate and extras fill themselves in; anything uncertain is highlighted. | One tap opens your email with a polite letter citing 49 CFR 371.3 and starts a five-business-day clock. | Log what the broker's record shows and see what the shipper paid, what you got and what the broker kept. |

| Requests | Insights | Scorecard |
| :---: | :---: | :---: |
| <img src="docs/images/screenshots/small/06-requests.png" width="250" alt="Open and overdue records requests"> | <img src="docs/images/screenshots/small/07-insights.png" width="250" alt="Broker share overall, by month and by lane"> | <img src="docs/images/screenshots/small/08-scorecard.png" width="250" alt="Brokers graded A to F"> |
| Every request with its clock. Overdue ones get a follow-up letter in one tap. | Broker share overall, month by month, by lane, and the biggest cuts. | Brokers graded A to F on who answers on time, who stalls and who asks for a waiver. |

<p align="center">
  <img src="docs/images/screenshots/small/09-loads-dark.png" width="250" alt="Loads in dark mode">
  &nbsp;&nbsp;
  <img src="docs/images/screenshots/small/10-detail-dark.png" width="250" alt="An overdue request in dark mode">
  <br><sub>Dark mode follows your phone's setting.</sub>
</p>

## Features

**Loads**
- Log brokered loads: broker and MC number, load number, lane, pickup and
  delivery dates, linehaul, extras (fuel, detention, lumper, layover, extra
  stops, TONU, driver assist, tarp), miles, weight, equipment and commodity.
- Loads are grouped by month with your total pay and the carrier/broker split
  across loads with records.

**Rate confirmation scanning**
- Snap a photo, pick a screenshot, or import a PDF from email or Files.
- Text is read on the phone with Google ML Kit's bundled Latin model. PDFs
  use their text layer, and scanned PDFs are rendered and read page by page.
- A parser driven by [layout templates](docs/TEMPLATES.md#rate-confirmation-templates)
  finds the broker, MC number, email, contact, lane, dates, linehaul,
  extras, total, miles, weight, equipment and commodity. It skips your own MC
  number and email, ignores detention terms like "$50/hr after 2 hours", and
  ignores the terms-and-conditions fine print.
- Every field gets a confidence score; uncertain ones are outlined in amber.

**Records requests**
- One tap emails a letter that cites 49 CFR 371.3(c), lists what the record
  must show under 371.3(a), and asks for a reply by a specific date.
- The clock counts five business days, skipping weekends and observed U.S.
  federal holidays. You can change the window in Settings.
- Preview and edit any letter, or share or copy it if you don't use email.
- Overdue requests get a follow-up letter; brokers who cite a waiver get a
  reply asking for the clause and the signed agreement.
- Letters are [versioned files](docs/TEMPLATES.md#letter-templates), so they
  can follow the rule as it changes. Each request remembers the version sent.

**Insights and scorecard**
- Broker share per load and per lane, with shipper and carrier rate per mile.
- Six-month chart of your pay and the brokers' share.
- A to F broker grades: on-time answers earn full marks; late or partial
  answers, waiver requests, refusals and overdue requests cost points.

**Your data**
- JSON backup and restore, CSV export for spreadsheets or your accountant,
  and erase-everything.
- Sample data to explore the app before entering your own.

## Privacy

Brokercut is built so your rates never leave your phone.

- **No account and no server.** Loads, brokers, requests and records live in
  a SQLite database in the app's private storage.
- **No network access on Android.** Release builds carry no `INTERNET`
  permission at all; libraries that ask for it have it stripped. CI checks
  every release APK and fails the build if network access ever comes back.
- **No cloud backup.** Android's automatic backup is turned off so the
  database isn't copied to anyone's cloud. Use *Settings → Export a backup*
  and keep the file where you choose.
- **On-device text recognition.** Rate confirmations are read with the ML Kit
  model bundled in the app; images are not uploaded. ML Kit is a Google SDK,
  and Google's [ML Kit terms](https://developers.google.com/ml-kit/terms)
  say its APIs may contact Google to report usage metrics. On Android that is
  impossible because the app has no network access; on iOS, apps cannot opt
  out of network access, so see Google's terms.
- **Letters go out only when you send them**, through your own email app.

## Install

### Android

1. Open the [latest release](https://github.com/lobojoel2003/Brokercut/releases/latest).
2. Download `brokercut-<version>-android-arm64-v8a.apk` (most phones from
   2017 on) or the larger `-universal.apk` if you're not sure.
3. Open the file and allow your browser or file manager to install apps.

When updating, download the same kind of APK you installed the first time
(per-ABI and universal APKs are numbered differently, and Android refuses
what looks like a downgrade). Each release lists SHA-256 checksums in
`SHA256SUMS.txt`.

### iPhone

Brokercut isn't on the App Store yet. Each release includes an **unsigned**
`brokercut-<version>-ios-unsigned.ipa`. Sign and install it with your own
Apple ID using a sideloading tool such as AltStore or Sideloadly, or build it
from source with Xcode (below).

## Build from source

You need [Flutter 3.50.3](https://docs.flutter.dev/install) (the exact version
is pinned in `pubspec.yaml`), plus Android Studio or Xcode.

```bash
git clone https://github.com/lobojoel2003/Brokercut.git
```

```bash
cd Brokercut && flutter pub get
```

Run it on a connected phone or emulator:

```bash
flutter run
```

For iOS, fetch the ML Kit text model once first. It is Google's binary, so it
isn't committed:

```bash
ios/download_mlkit_bundles.sh
```

Release builds:

```bash
flutter build apk --release --split-per-abi
```

```bash
flutter build ios --release
```

Android release signing reads `android/key.properties` (see
[RELEASING.md](RELEASING.md#android-signing)); without it, release builds use
the debug key.

## Tests

```bash
flutter test
```

The suite covers the business-day clock and federal holidays, money parsing,
the letter engine and every bundled letter, the rate confirmation parser
against several layouts (key-value PDF text, OCR'd tables, multi-stop loads
with fine print, and a broker template), the SQLite store and backups, the
analytics and scorecard, and the main screens.

The screenshots in this README are rendered from the real widgets with sample
data, so they stay accurate:

```bash
BROKERCUT_SCREENSHOTS=1 flutter test test/screenshots_test.dart && python3 tool/screenshots/compose.py
```

## Project layout

```text
lib/
  main.dart                 App entry point
  src/
    core/                   Money and the business-day clock
    data/                   Models, SQLite schema and migrations, sample data
    domain/                 Broker share, lanes and the scorecard
    letters/                Versioned letter templates and rendering
    ratecon/                OCR/PDF reading and the rate confirmation parser
    state/                  App state (provider + ChangeNotifier)
    theme/                  Colors and typography
    ui/                     Screens and widgets
assets/
  letters/                  Letter templates, one file per version
  ratecon_templates/        Rate confirmation layout templates (JSON)
test/                       Unit, widget and screenshot tests
tool/                       Versioning, CI helpers, branding and screenshots
```

## Versioning and releases

Brokercut follows [Semantic Versioning](https://semver.org). The version in
`pubspec.yaml` has two parts, `1.2.0+7`: the version name, and a build number
that goes up by one with every release and becomes the Android `versionCode`
and iOS `CFBundleVersion`. Releases are tagged `vX.Y.Z`, and every change is
listed in the [changelog](CHANGELOG.md).

Pushing a tag runs the release workflow, which checks that the tag, the
`pubspec.yaml` version and the changelog agree, runs the tests, and publishes
a GitHub release with per-ABI and universal APKs, an Android App Bundle, an
unsigned iOS IPA and checksums. See [RELEASING.md](RELEASING.md).

Every push and pull request runs CI: formatting, `flutter analyze`, the tests
with coverage, a release Android build with the no-network check, and an
unsigned iOS build.

## Roadmap

- Broker layout templates contributed from real rate confirmations
  ([how to write one](docs/TEMPLATES.md#rate-confirmation-templates)).
- Letter templates updated when FMCSA finalizes the rule.
- Attach the scanned rate confirmation to records requests.
- Reminders when a request comes due.
- F-Droid and App Store distribution.

## Contributing

Bug reports, broker layout templates and letter improvements are very
welcome. Please read [CONTRIBUTING.md](CONTRIBUTING.md). Never attach a real
rate confirmation to a public issue; redact it first.

## Not legal advice

Brokercut helps you exercise the right of review in 49 CFR 371.3. It is not a
law firm and does not give legal advice. The five-business-day window follows
FMCSA's December 2026 supplemental proposal, which is not yet final. If a
broker's contract or answer raises a legal question, talk to a lawyer or your
association.

## License

Brokercut is free software, released under the
[GNU General Public License v3.0](LICENSE).

Text recognition uses [Google ML Kit](https://developers.google.com/ml-kit),
which is distributed by Google under its own terms and is not open source.
PDF reading uses [PDFium](https://pdfium.googlesource.com/pdfium/) through
[pdfrx](https://pub.dev/packages/pdfrx). The full list of open-source
licenses is in the app under *Settings → Open-source licenses*.
