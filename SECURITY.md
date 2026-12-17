# Security policy

Brokercut stores carriers' rates and business details on their phones, so
security and privacy bugs matter.

## Supported versions

Only the latest release receives fixes.

## Reporting a vulnerability

Please report privately through GitHub's
[private vulnerability reporting](https://github.com/lobojoel2003/Brokercut/security/advisories/new)
rather than a public issue. Include the app version, the platform and steps
to reproduce. Expect an acknowledgement within a week.

Examples of what we want to hear about:

- Any way data could leave the device without the user sending it, including
  a dependency that adds network access.
- Ways another app could read Brokercut's database or files.
- Backup files that leak data they shouldn't (for example private file paths).
- Malformed rate confirmations, PDFs or backup files that crash the app or
  corrupt data.

Please don't include real rate confirmations or other people's data in
reports; a redacted or synthetic example is enough.
