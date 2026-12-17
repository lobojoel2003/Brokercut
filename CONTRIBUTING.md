# Contributing to Brokercut

Thanks for helping. Brokercut exists to make one federal right usable by the
smallest carriers, and it gets better with every real-world rate confirmation
layout, letter improvement and bug report.

## Ways to help

- **Broker layout templates.** If the scanner misreads a broker's rate
  confirmations, a template fixes it for everyone. See
  [docs/TEMPLATES.md](docs/TEMPLATES.md#adding-a-broker-template).
- **Letters.** Suggest clearer or more effective wording, or updates when the
  rule changes. See [letter templates](docs/TEMPLATES.md#letter-templates).
- **Bugs and ideas.** Open an issue using the templates.
- **Code.** Pick an open issue, or open one first for anything large.

## Protect drivers' data

Rate confirmations contain rates, names, phone numbers and addresses.
**Never post an unredacted rate confirmation, screenshot or backup file in an
issue or pull request.** Replace real names, numbers and rates with made-up
ones, keep the layout, and use `.example` email domains.

## Development

You need Flutter 3.50.3 (pinned in `pubspec.yaml`).

```bash
flutter pub get
```

```bash
flutter test
```

Before you push, make sure these pass, because CI runs them:

```bash
dart format --set-exit-if-changed .
```

```bash
flutter analyze --fatal-infos --fatal-warnings
```

- Keep logic out of widgets. Parsing, dates, money and analytics live in
  `lib/src/{core,data,domain,letters,ratecon}` and have unit tests.
- Money is stored in whole cents (`int`), never `double`.
- Schema changes need a new step in `lib/src/data/database.dart` and a bump
  of `kSchemaVersion`. Never edit an old migration step.
- Released letter templates are never edited in place; add a new version.
- If you change how a screen looks, regenerate the README screenshots:

  ```bash
  BROKERCUT_SCREENSHOTS=1 flutter test test/screenshots_test.dart && python3 tool/screenshots/compose.py
  ```

## Pull requests

- One topic per pull request, with a short description of what and why.
- Add or update tests for behaviour changes.
- Add a line under `## [Unreleased]` in `CHANGELOG.md` for anything a user
  would notice.
- By contributing you agree that your contribution is licensed under the
  GPL-3.0, like the rest of the project.

## Code of conduct

Be respectful and assume good faith. Harassment, personal attacks or
publishing someone's private information will get you removed from the
project.
