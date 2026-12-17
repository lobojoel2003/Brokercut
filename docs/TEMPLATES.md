# Templates

Brokercut keeps two kinds of templates as plain files, so they can change
without code changes and anyone can review them in a pull request.

- [Rate confirmation templates](#rate-confirmation-templates) teach the
  scanner a broker's document layout.
- [Letter templates](#letter-templates) are the records request, follow-up
  and waiver reply, versioned so they can follow the rule as it changes.

## Rate confirmation templates

The scanner turns a photo or PDF into text on the phone, then
`RateConParser` (`lib/src/ratecon/ratecon_parser.dart`) reads that text. It
looks for labels such as "Load #", "Line Haul" or "Consignee" and takes the
value on the same line or the next one. Which labels it looks for comes from
JSON templates in `assets/ratecon_templates/`.

### How templates are chosen

- `generic.json` holds the wording most rate confirmations share. It is always
  applied and must stay.
- A **broker template** has `match` phrases. When a document contains any of
  them, the template with the most matching phrases is laid over the generic
  one: its labels are tried first, then the generic labels.
- A broker template can also fix the broker's name, MC number and email, so
  those are always right for that broker's documents.

### Format

```json
{
  "id": "acme-example",
  "name": "Acme Example Brokerage",
  "version": "1.0.0",
  "match": ["acme example brokerage"],
  "broker": {
    "name": "Acme Example Brokerage",
    "mc": "000999",
    "email": "tenders@acme.example"
  },
  "labels": {
    "linehaul": ["haul pay"],
    "total": ["settlement total"],
    "reference": ["tender #"]
  },
  "extras": {
    "stopOff": ["additional drop"]
  }
}
```

| Key | Meaning |
| --- | --- |
| `id` | Unique, lowercase, dashes. Also the file name: `acme-example.json`. |
| `name` | Shown to people reviewing templates. |
| `version` | Semantic version of the template. Bump it when you change it. |
| `match` | Lowercase phrases that identify this broker's documents. Prefer the legal name as printed, and avoid words other brokers use. |
| `broker` | Optional. Fixed name, MC number and email for this broker. |
| `labels` | Field name to label phrases (lowercase). |
| `extras` | Extra-pay kind to label phrases (lowercase). |

**Label fields:** `reference`, `linehaul`, `total`, `origin`, `destination`,
`miles`, `weight`, `equipment`, `commodity`, `brokerName`, `brokerContact`,
and `terms` (phrases that start the fine print, which the parser ignores).

**Extra kinds:** `fuel`, `detention`, `lumper`, `layover`, `stopOff`, `tonu`,
`driverAssist`, `tarp`, `other`.

### Matching rules worth knowing

- Labels match whole words, case-insensitively. `"pick"` does not match
  "pickup"; list both if a broker uses both.
- Money is read from the same line after the label, taking the last amount on
  the line (the extended total in charge tables), or from the next line if the
  label stands alone.
- Lines that state a rate rather than a charge, such as "$50/hr after 2 hrs",
  "$0.45 per mile" or "free time", are skipped.
- The final destination is the last delivery stop before the terms section;
  the origin is the first pickup.
- The carrier's own MC number, email and phone (from the profile) are never
  taken as the broker's.

### Adding a broker template

1. Get a rate confirmation from that broker and **redact it**: replace the
   carrier's details, rates, addresses and people's names with made-up ones,
   but keep the labels and layout exactly as printed.
2. Save the redacted text (what the scanner would read) as
   `test/fixtures/ratecons/<broker-id>.txt`.
3. Add `assets/ratecon_templates/<broker-id>.json` and list it in
   `assets/ratecon_templates/index.json`.
4. Add a test in `test/ratecon/ratecon_parser_test.dart` that parses the
   fixture and checks every field you expect.
5. Run `flutter test` and open a pull request.

Please never commit an unredacted rate confirmation, and never put real
carrier or rate details in an issue.

## Letter templates

Letters live in `assets/letters/`, one file per version, and are listed in
`assets/letters/index.json`.

| Template | Used for |
| --- | --- |
| `records-request` | The first request for the broker's record of a load. |
| `records-follow-up` | After the requested date passes without the record. |
| `waiver-reply` | When the broker says the carrier waived its right of review. |

### Format

Each file starts with front matter, then the body:

```text
---
id: records-request
version: 1.0.0
title: Request to review the brokerage record
purpose: First request for the broker's record of one load.
basis: 49 CFR 371.3
updated: 2026-12-17
subject: Records request under 49 CFR 371.3: {{#load.reference}}load {{load.reference}}, {{/load.reference}}{{load.origin}} to {{load.destination}}
changes: What changed in this version, in one sentence.
---
Hello{{#broker.contact}} {{broker.contact}}{{/broker.contact}},
...
```

Placeholders use a small Mustache subset:

- `{{name}}` inserts a value.
- `{{#name}}...{{/name}}` keeps the block only when the value is not empty.
- `{{^name}}...{{/name}}` keeps the block only when the value is empty.

| Placeholder | Value |
| --- | --- |
| `carrier.company`, `carrier.contact`, `carrier.mc`, `carrier.dot`, `carrier.email`, `carrier.phone`, `carrier.address` | From *Settings → Your company* |
| `broker.name`, `broker.mc`, `broker.contact`, `broker.email` | The load's broker |
| `load.reference`, `load.origin`, `load.destination`, `load.lane`, `load.pickup`, `load.delivery`, `load.carrierPay` | The load |
| `request.date` | Today, e.g. "Thursday, December 17, 2026" |
| `request.due` | Reply-by date: today plus the reply window in business days |
| `request.days` | The reply window, e.g. "5" |
| `request.sentOn`, `request.originalDue` | For follow-ups: when the first request was sent and when it was due |

### Changing a letter

Never edit a released version in place: requests record the version they
were sent with, and people may have pinned it.

1. Copy the newest file to a new version, for example
   `records-request.v1.1.0.txt`, and set `version:` and `updated:`.
2. Describe the change in `changes:`.
3. Add the file to `assets/letters/index.json`.
4. Run `flutter test`: every bundled letter is rendered in the tests and must
   leave no `{{placeholders}}` behind.

Use a **major** version when the legal basis changes (for example, when FMCSA
finalizes the rule), a **minor** version for new content, and a **patch**
version for wording fixes. The app uses the newest version unless a driver
pins an older one in *Settings → Letter templates*.

Letters should stay polite and factual, cite only rules that are in force (or
say clearly that a rule is proposed), and make no legal threats.
