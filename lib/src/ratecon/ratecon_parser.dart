import '../core/money.dart';
import '../data/models.dart';
import 'ratecon_template.dart';

/// Fields the parser can fill, used to flag what the driver should review.
enum RateConField {
  brokerName,
  brokerMc,
  brokerEmail,
  brokerPhone,
  brokerContact,
  reference,
  origin,
  destination,
  pickupDate,
  deliveryDate,
  linehaul,
  extras,
  total,
  miles,
  weight,
  equipment,
  commodity,
}

/// What the parser read from a rate confirmation.
class ParsedRateCon {
  ParsedRateCon({required this.templateId});

  final String templateId;
  String? brokerName;
  String? brokerMc;
  String? brokerEmail;
  String? brokerPhone;
  String? brokerContact;
  String? reference;
  String? originCity;
  String? originState;
  String? destCity;
  String? destState;
  DateTime? pickupDate;
  DateTime? deliveryDate;
  Cents? linehaul;
  Cents? total;
  final List<LoadExtra> extras = [];
  int? miles;
  int? weightLbs;
  String? equipment;
  String? commodity;

  /// Confidence per field found, 0..1.
  final Map<RateConField, double> confidence = {};

  /// Fields worth a second look before saving.
  Set<RateConField> get needsReview => {
    for (final e in confidence.entries)
      if (e.value < 0.75) e.key,
  };

  Set<RateConField> get found => confidence.keys.toSet();

  bool get isEmpty => confidence.isEmpty;
}

class _Line {
  _Line(this.index, this.text) : lower = text.toLowerCase();
  final int index;
  final String text;
  final String lower;
}

class _Money {
  _Money(this.cents, this.start, this.end);
  final Cents cents;
  final int start;
  final int end;
}

const Set<String> _states = {
  'AL', 'AK', 'AZ', 'AR', 'CA', 'CO', 'CT', 'DE', 'DC', 'FL', 'GA', 'HI', 'ID',
  'IL', 'IN', 'IA', 'KS', 'KY', 'LA', 'ME', 'MD', 'MA', 'MI', 'MN', 'MS', 'MO',
  'MT', 'NE', 'NV', 'NH', 'NJ', 'NM', 'NY', 'NC', 'ND', 'OH', 'OK', 'OR', 'PA',
  'RI', 'SC', 'SD', 'TN', 'TX', 'UT', 'VT', 'VA', 'WA', 'WV', 'WI', 'WY',
  // Canadian provinces, for cross-border freight.
  'AB', 'BC', 'MB', 'NB', 'NL', 'NS', 'ON', 'PE', 'QC', 'SK',
};

const Map<String, String> _equipment = {
  'dry van': 'Dry Van',
  'reefer': 'Reefer',
  'refrigerated': 'Reefer',
  'flatbed': 'Flatbed',
  'flat bed': 'Flatbed',
  'step deck': 'Step Deck',
  'stepdeck': 'Step Deck',
  'conestoga': 'Conestoga',
  'power only': 'Power Only',
  'hotshot': 'Hotshot',
  'hot shot': 'Hotshot',
  'rgn': 'RGN',
  'lowboy': 'Lowboy',
  'box truck': 'Box Truck',
  'tanker': 'Tanker',
  'van': 'Dry Van',
};

const Map<String, int> _months = {
  'jan': 1,
  'feb': 2,
  'mar': 3,
  'apr': 4,
  'may': 5,
  'jun': 6,
  'jul': 7,
  'aug': 8,
  'sep': 9,
  'oct': 10,
  'nov': 11,
  'dec': 12,
};

final RegExp _moneyStrict = RegExp(
  r'(\$\s?\d{1,3}(?:,\d{3})+(?:\.\d{2})?|\$\s?\d+(?:\.\d{2})?|\b\d{1,3}(?:,\d{3})+\.\d{2}\b|\b\d+\.\d{2}\b|\b\d{1,3}(?:,\d{3})+\b)',
);
final RegExp _moneyLoose = RegExp(r'\b\d{2,6}(?:\.\d{1,2})?\b');
final RegExp _unitAfter = RegExp(
  r'^\s*(?:lbs?\b|pounds|mi\b|miles|pcs|pieces|pallets|plts|skids|cases|ft\b|feet|°|deg|%|/\s*(?:mi|mile|hr|hour|day)|per\s+(?:mile|hour|hr|day))',
  caseSensitive: false,
);
final RegExp _cityState = RegExp(
  r"([A-Za-z][A-Za-z.'\- ]{1,32}?)\s*,\s*([A-Z]{2})\b\.?(?:\s+(\d{5})(?:-\d{4})?|\s+([A-Za-z]\d[A-Za-z] ?\d[A-Za-z]\d))?",
);
final RegExp _email = RegExp(r'[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}');
final RegExp _phone = RegExp(r'(?:\+?1[\s.\-]?)?\(?\b(\d{3})\)?[\s.\-]?(\d{3})[\s.\-](\d{4})\b');
final RegExp _mc = RegExp(
  r'\bMC\s*(?:#|No\.?|Number|Num)?\s*[:#\-]?\s*(\d{4,8})\b',
  caseSensitive: false,
);
final RegExp _numericDate = RegExp(r'\b(\d{1,2})[/\-.](\d{1,2})[/\-.](\d{2,4})\b');
final RegExp _isoDate = RegExp(r'\b(20\d{2})-(\d{1,2})-(\d{1,2})\b');
final RegExp _namedDate = RegExp(
  r'\b(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Sept|Oct|Nov|Dec)[a-z]*\.?\s+(\d{1,2})(?:st|nd|rd|th)?,?\s+(\d{4})\b',
  caseSensitive: false,
);
final RegExp _rateTerms = RegExp(
  r'(/\s*(?:hr|hour|day|mi|mile)\b|per\s+(?:hour|hr|day|mile)|hourly|after\s+\d+\s*(?:hrs?|hours)|free\s+time)',
  caseSensitive: false,
);
final RegExp _companyWords = RegExp(
  r'\b(logistics|freight|brokerage|transport|transportation|shipping|supply chain|cargo|express|solutions|global|llc|inc|corp|corporation|company|co\.)\b',
  caseSensitive: false,
);

/// Reads a rate confirmation's text (from OCR or a PDF text layer).
///
/// Pure Dart and deterministic, so every layout rule is unit-tested.
class RateConParser {
  RateConParser(this.templates);

  final RateConTemplateSet templates;

  /// Parses [text]. The carrier's own MC, email and company name are skipped
  /// so they aren't mistaken for the broker's.
  ParsedRateCon parse(String text, {CarrierProfile? carrier}) {
    final template = templates.resolve(text);
    final result = ParsedRateCon(templateId: template.id);
    final lines = _lines(text);
    if (lines.isEmpty) return result;

    final termsStart = _termsStart(lines, template);
    final body = lines.where((l) => l.index < termsStart).toList();

    _broker(result, lines, body, template, carrier);
    _reference(result, body, template);
    _stops(result, body, template);
    _money(result, body, template);
    _details(result, body, template);
    return result;
  }

  List<_Line> _lines(String text) {
    final out = <_Line>[];
    for (final raw in text.replaceAll('\r', '').split('\n')) {
      final t = raw
          .replaceAll('\t', '  ')
          .replaceAll(RegExp('[\u2013\u2014]'), '-')
          .replaceAll(RegExp(r'[ \u00a0]{2,}'), '  ')
          .trim();
      if (t.isNotEmpty) out.add(_Line(out.length, t));
    }
    return out;
  }

  int _termsStart(List<_Line> lines, RateConTemplate t) {
    final markers = t.labels['terms'] ?? const [];
    for (final l in lines) {
      // Only treat it as the terms section once past the first third.
      if (l.index < lines.length / 3) continue;
      if (markers.any(l.lower.contains)) return l.index;
    }
    return lines.length;
  }

  /// Finds [label] in [line] as a whole phrase. Returns the index just after
  /// the label, or -1.
  int _labelEnd(String lower, String label) {
    var from = 0;
    while (true) {
      final i = lower.indexOf(label, from);
      if (i < 0) return -1;
      final beforeOk = i == 0 || !_isWordChar(lower.codeUnitAt(i - 1));
      final end = i + label.length;
      final lastIsWord = _isWordChar(label.codeUnitAt(label.length - 1));
      final afterOk = !lastIsWord || end >= lower.length || !_isWordChar(lower.codeUnitAt(end));
      if (beforeOk && afterOk) return end;
      from = i + 1;
    }
  }

  static bool _isWordChar(int c) =>
      (c >= 48 && c <= 57) || (c >= 97 && c <= 122) || (c >= 65 && c <= 90);

  /// Text after a label on the same line, without separators.
  String _afterLabel(_Line line, int end) =>
      line.text.substring(end).replaceFirst(RegExp(r'^[\s:#.\-=]+'), '').trim();

  List<_Money> _moneyIn(String text, {bool loose = false}) {
    final out = <_Money>[];
    for (final m in _moneyStrict.allMatches(text)) {
      if (_unitAfter.hasMatch(text.substring(m.end))) continue;
      final cents = parseCents(m.group(0));
      if (cents != null) out.add(_Money(cents, m.start, m.end));
    }
    if (out.isEmpty && loose) {
      for (final m in _moneyLoose.allMatches(text)) {
        if (_unitAfter.hasMatch(text.substring(m.end))) continue;
        final cents = parseCents(m.group(0));
        if (cents != null && cents >= 5000) out.add(_Money(cents, m.start, m.end));
      }
    }
    return out;
  }

  /// The money amount for the first line carrying one of [labels].
  ///
  /// Looks on the same line after the label (taking the last amount, which
  /// is the extended total in charge tables) and then on the next line.
  ({Cents cents, int line})? _labeledMoney(
    List<_Line> lines,
    List<String> labels, {
    Set<int> skipLines = const {},
    bool Function(String afterLabel)? reject,
  }) {
    for (final label in labels) {
      for (final line in lines) {
        if (skipLines.contains(line.index)) continue;
        final end = _labelEnd(line.lower, label);
        if (end < 0) continue;
        final after = line.text.substring(end);
        if (reject != null && reject(after.toLowerCase())) continue;
        if (_rateTerms.hasMatch(after)) continue;
        final same = _moneyIn(after, loose: RegExp(r'^\s*[:$]').hasMatch(after));
        if (same.isNotEmpty) return (cents: same.last.cents, line: line.index);
        if (after.trim().replaceAll(RegExp(r'[:#\s]'), '').isEmpty &&
            line.index + 1 < lines.length) {
          final next = lines.firstWhere((l) => l.index == line.index + 1, orElse: () => line);
          if (next != line && !_rateTerms.hasMatch(next.text)) {
            final m = _moneyIn(next.text);
            if (m.isNotEmpty && next.text.length < 24) {
              return (cents: m.last.cents, line: next.index);
            }
          }
        }
      }
    }
    return null;
  }

  // ---------------------------------------------------------------- broker

  void _broker(
    ParsedRateCon r,
    List<_Line> all,
    List<_Line> body,
    RateConTemplate t,
    CarrierProfile? carrier,
  ) {
    final carrierMc = _digits(carrier?.mcNumber);
    final carrierEmail = carrier?.email.toLowerCase().trim();
    final carrierName = carrier?.companyName.toLowerCase().trim();

    // MC number: first one that isn't the carrier's and isn't labeled carrier.
    if (t.brokerMc != null) {
      r.brokerMc = t.brokerMc;
      r.confidence[RateConField.brokerMc] = 0.95;
    } else {
      for (final l in all) {
        for (final m in _mc.allMatches(l.text)) {
          final mc = m.group(1)!;
          if (mc == carrierMc) continue;
          final before = l.lower.substring(0, m.start);
          if (before.contains('carrier')) continue;
          if (before.trim().isEmpty && l.text.length < 24) {
            // "Carrier" heading a line or two above a bare MC line.
            final above = all
                .where((x) => x.index < l.index && x.index >= l.index - 2)
                .map((x) => x.lower);
            if (above.any((a) => a.contains('carrier') && !a.contains('broker'))) {
              continue;
            }
          }
          r.brokerMc = mc;
          r.confidence[RateConField.brokerMc] = before.contains('broker') || l.index < 8
              ? 0.9
              : 0.7;
          break;
        }
        if (r.brokerMc != null) break;
      }
    }

    // Email: avoid the carrier's own and prefer non-billing addresses.
    if (t.brokerEmail != null) {
      r.brokerEmail = t.brokerEmail;
      r.confidence[RateConField.brokerEmail] = 0.95;
    } else {
      final emails = <String>[];
      for (final l in all) {
        for (final m in _email.allMatches(l.text)) {
          final e = m.group(0)!.toLowerCase();
          if (e == carrierEmail || emails.contains(e)) continue;
          final lineLower = l.lower;
          if (lineLower.contains('carrier') && !lineLower.contains('broker')) continue;
          emails.add(e);
        }
      }
      if (emails.isNotEmpty) {
        final billing = RegExp(r'^(ap|billing|invoice|invoices|accounting|pod|payables|factoring)');
        final preferred = emails.firstWhere(
          (e) => !billing.hasMatch(e),
          orElse: () => emails.first,
        );
        r.brokerEmail = preferred;
        r.confidence[RateConField.brokerEmail] =
            emails.length == 1 || emails.where((e) => !billing.hasMatch(e)).length == 1
            ? 0.85
            : 0.7;
      }
    }

    // Name.
    if (t.brokerName != null) {
      r.brokerName = t.brokerName;
      r.confidence[RateConField.brokerName] = 0.95;
    } else {
      String? name;
      var conf = 0.0;
      for (final label in t.labels['brokerName'] ?? const <String>[]) {
        for (final l in body.take(40)) {
          final end = _labelEnd(l.lower, label);
          if (end < 0 || end > 20) continue;
          final value = _cleanName(_afterLabel(l, end));
          if (value != null && !_isCarrierName(value, carrierName)) {
            name = value;
            conf = 0.85;
            break;
          }
        }
        if (name != null) break;
      }
      if (name == null) {
        for (final l in body.take(10)) {
          if (!_companyWords.hasMatch(l.text)) continue;
          if (l.lower.contains('carrier') || l.lower.contains('rate confirmation')) continue;
          final value = _cleanName(l.text);
          if (value != null && !_isCarrierName(value, carrierName)) {
            name = value;
            conf = l.index < 3 ? 0.8 : 0.65;
            break;
          }
        }
      }
      if (name == null && r.brokerEmail != null) {
        final domain = r.brokerEmail!.split('@').last.split('.').first;
        if (domain.length > 2 &&
            !{'gmail', 'yahoo', 'outlook', 'hotmail', 'aol', 'icloud'}.contains(domain)) {
          name = domain[0].toUpperCase() + domain.substring(1);
          conf = 0.4;
        }
      }
      if (name != null) {
        r.brokerName = name;
        r.confidence[RateConField.brokerName] = conf;
      }
    }

    // Contact person.
    for (final label in t.labels['brokerContact'] ?? const <String>[]) {
      for (final l in body) {
        final end = _labelEnd(l.lower, label);
        if (end < 0) continue;
        final m = RegExp(r"^[\s:#\-]*([A-Z][a-zA-Z'\-]+(?: [A-Z][a-zA-Z'\-]+){0,2})")
            .firstMatch(l.text.substring(end));
        if (m != null) {
          final contact = m.group(1)!.trim();
          if (!_companyWords.hasMatch(contact) && contact.length > 2) {
            r.brokerContact = contact;
            r.confidence[RateConField.brokerContact] = 0.75;
            break;
          }
        }
      }
      if (r.brokerContact != null) break;
    }

    // Phone: first in the header area that isn't on a carrier line.
    final carrierPhone = _digits(carrier?.phone);
    for (final l in body.take(15)) {
      if (l.lower.contains('carrier')) continue;
      final m = _phone.firstMatch(l.text);
      if (m == null) continue;
      final digits = '${m.group(1)}${m.group(2)}${m.group(3)}';
      if (carrierPhone != null && carrierPhone.endsWith(digits)) continue;
      r.brokerPhone = '(${m.group(1)}) ${m.group(2)}-${m.group(3)}';
      r.confidence[RateConField.brokerPhone] = l.index < 5 ? 0.8 : 0.65;
      break;
    }
  }

  bool _isCarrierName(String value, String? carrierName) =>
      carrierName != null && carrierName.isNotEmpty && value.toLowerCase().contains(carrierName);

  String? _cleanName(String raw) {
    var v = raw
        .split(RegExp(r'\s{2,}|\||•|·'))
        .first
        .replaceAll(RegExp(r'\bMC\s*#?.*$', caseSensitive: false), '')
        .replaceAll(RegExp(r'\b\d{3,}.*$'), '')
        .replaceAll(RegExp(r'[,;:\s]+$'), '')
        .trim();
    if (v.length < 3 || v.length > 60) return null;
    if (!RegExp('[A-Za-z]{2,}').hasMatch(v)) return null;
    if (_email.hasMatch(v)) return null;
    if (v == v.toUpperCase()) {
      const keep = {'LLC', 'LP', 'LLP', 'USA', 'II', 'III'};
      v = v
          .split(' ')
          .map((w) => w.isEmpty || keep.contains(w) ? w : w[0] + w.substring(1).toLowerCase())
          .join(' ');
    }
    return v;
  }

  String? _digits(String? s) {
    if (s == null) return null;
    final d = s.replaceAll(RegExp(r'\D'), '');
    return d.isEmpty ? null : d;
  }

  // ------------------------------------------------------------- reference

  void _reference(ParsedRateCon r, List<_Line> body, RateConTemplate t) {
    final value = RegExp(r'^[\s:#.\-]*(?:#\s*)?([A-Z0-9][A-Z0-9\-]{2,24})', caseSensitive: false);
    for (final label in t.labels['reference'] ?? const <String>[]) {
      for (final l in body) {
        final end = _labelEnd(l.lower, label);
        if (end < 0) continue;
        var m = value.firstMatch(l.text.substring(end));
        if (m == null && l.index + 1 < body.length) {
          final next = body.firstWhere((x) => x.index == l.index + 1, orElse: () => l);
          if (next != l && next.text.length <= 24) m = value.firstMatch(next.text);
        }
        if (m == null) continue;
        final ref = m.group(1)!;
        if (!RegExp(r'\d').hasMatch(ref)) continue;
        if (RegExp(r'^MC', caseSensitive: false).hasMatch(ref)) continue;
        r.reference = ref.toUpperCase();
        r.confidence[RateConField.reference] = 0.9;
        return;
      }
    }
  }

  // ----------------------------------------------------------------- stops

  void _stops(ParsedRateCon r, List<_Line> body, RateConTemplate t) {
    final originLabels = t.labels['origin'] ?? const <String>[];
    final destLabels = t.labels['destination'] ?? const <String>[];

    ({String city, String state, int line})? cityNear(int from, {int span = 6}) {
      for (final l in body.where((l) => l.index >= from && l.index <= from + span)) {
        for (final m in _cityState.allMatches(l.text)) {
          final state = m.group(2)!.toUpperCase();
          if (!_states.contains(state)) continue;
          final city = _cleanCity(m.group(1)!);
          if (city == null) continue;
          return (city: city, state: state, line: l.index);
        }
      }
      return null;
    }

    DateTime? dateNear(int from, {int span = 6}) {
      for (final l in body.where((l) => l.index >= from && l.index <= from + span)) {
        final d = _date(l.text);
        if (d != null) return d;
      }
      return null;
    }

    List<int> labelLines(List<String> labels, {required List<String> exclude}) {
      final out = <int>{};
      for (final l in body) {
        for (final label in labels) {
          final end = _labelEnd(l.lower, label);
          if (end < 0) continue;
          final start = end - label.length;
          // Only count labels near the start of a line, e.g. "Pickup 1:".
          if (start > 12) continue;
          if (exclude.any((x) => _labelEnd(l.lower, x) >= 0)) continue;
          out.add(l.index);
          break;
        }
      }
      return out.toList()..sort();
    }

    final originLines = labelLines(originLabels, exclude: destLabels);
    final destLines = labelLines(destLabels, exclude: originLabels);

    for (final i in originLines) {
      final c = cityNear(i);
      if (c != null) {
        r.originCity = c.city;
        r.originState = c.state;
        r.confidence[RateConField.origin] = 0.85;
        final d = dateNear(i);
        if (d != null) {
          r.pickupDate = d;
          r.confidence[RateConField.pickupDate] = 0.8;
        }
        break;
      }
    }
    // Final destination: the last delivery stop with a city.
    for (final i in destLines.reversed) {
      final c = cityNear(i);
      if (c != null) {
        r.destCity = c.city;
        r.destState = c.state;
        r.confidence[RateConField.destination] = 0.85;
        final d = dateNear(i);
        if (d != null) {
          r.deliveryDate = d;
          r.confidence[RateConField.deliveryDate] = 0.8;
        }
        break;
      }
    }

    // Fallback: first and last City, ST outside the header.
    if (r.originCity == null || r.destCity == null) {
      final all = <({String city, String state, int line})>[];
      for (final l in body.skip(body.length > 12 ? 4 : 0)) {
        for (final m in _cityState.allMatches(l.text)) {
          final state = m.group(2)!.toUpperCase();
          final city = _cleanCity(m.group(1)!);
          if (_states.contains(state) && city != null) {
            all.add((city: city, state: state, line: l.index));
          }
        }
      }
      if (all.length >= 2) {
        if (r.originCity == null) {
          r.originCity = all.first.city;
          r.originState = all.first.state;
          r.confidence[RateConField.origin] = 0.5;
        }
        if (r.destCity == null) {
          r.destCity = all.last.city;
          r.destState = all.last.state;
          r.confidence[RateConField.destination] = 0.5;
        }
      }
    }
  }

  String? _cleanCity(String raw) {
    // Drop street fragments: keep the words after the last digit run.
    var city = raw.replaceAll(RegExp(r'^.*\d+\s*'), '').trim();
    city = city.replaceAll(RegExp(r'^(?:city|to|from|at)\s+', caseSensitive: false), '');
    city = city.replaceAll(
      RegExp(
        r'^(?:pick\s*up|pickup|delivery|shipper|consignee|origin|destination|stop\s*\d*)\s*[:\-]?\s*',
        caseSensitive: false,
      ),
      '',
    );
    if (city.length < 2 || city.length > 30) return null;
    if (RegExp(
      r'\b(suite|ste|street|st\.|ave|road|rd|blvd|hwy|dr\.)\b',
      caseSensitive: false,
    ).hasMatch(city)) {
      return null;
    }
    return city
        .split(RegExp(r'\s+'))
        .map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1).toLowerCase())
        .join(' ');
  }

  DateTime? _date(String text) {
    final iso = _isoDate.firstMatch(text);
    if (iso != null) {
      return _validDate(
        int.parse(iso.group(1)!),
        int.parse(iso.group(2)!),
        int.parse(iso.group(3)!),
      );
    }
    final num = _numericDate.firstMatch(text);
    if (num != null) {
      var year = int.parse(num.group(3)!);
      if (year < 100) year += 2000;
      return _validDate(year, int.parse(num.group(1)!), int.parse(num.group(2)!));
    }
    final named = _namedDate.firstMatch(text);
    if (named != null) {
      final month = _months[named.group(1)!.substring(0, 3).toLowerCase()]!;
      return _validDate(int.parse(named.group(3)!), month, int.parse(named.group(2)!));
    }
    return null;
  }

  DateTime? _validDate(int y, int m, int d) {
    if (y < 2000 || y > 2100 || m < 1 || m > 12 || d < 1 || d > 31) return null;
    final date = DateTime(y, m, d);
    return date.month == m ? date : null;
  }

  // ----------------------------------------------------------------- money

  void _money(ParsedRateCon r, List<_Line> body, RateConTemplate t) {
    bool notTotalOfSomethingElse(String after) =>
        RegExp(r'^\s*(miles|mileage|weight|pieces|pallets|pcs|lbs|stops)').hasMatch(after);
    bool confirmationHeader(String after) =>
        RegExp(r'^\s*(confirmation|con\b|agreement|sheet)').hasMatch(after);

    final usedLines = <int>{};

    final total = _labeledMoney(
      body,
      t.labels['total'] ?? const [],
      reject: (a) => notTotalOfSomethingElse(a) || confirmationHeader(a),
    );
    if (total != null) {
      r.total = total.cents;
      r.confidence[RateConField.total] = 0.85;
      usedLines.add(total.line);
    }

    final linehaul = _labeledMoney(
      body,
      t.labels['linehaul'] ?? const [],
      skipLines: usedLines,
      reject: (a) => confirmationHeader(a) || notTotalOfSomethingElse(a),
    );
    if (linehaul != null) {
      r.linehaul = linehaul.cents;
      r.confidence[RateConField.linehaul] = 0.85;
      usedLines.add(linehaul.line);
    }

    // Extras: one per line, money on the same line, skipping rate terms.
    for (final entry in t.extras.entries) {
      for (final l in body) {
        if (usedLines.contains(l.index)) continue;
        var matched = false;
        for (final label in entry.value) {
          final end = _labelEnd(l.lower, label);
          if (end < 0) continue;
          final after = l.text.substring(end);
          if (_rateTerms.hasMatch(after)) break;
          final money = _moneyIn(after);
          if (money.isEmpty || money.last.cents <= 0) break;
          r.extras.add(LoadExtra(kind: entry.key, amount: money.last.cents));
          usedLines.add(l.index);
          matched = true;
          break;
        }
        if (matched) break;
      }
    }
    if (r.extras.isNotEmpty) r.confidence[RateConField.extras] = 0.75;

    // Reconcile linehaul, extras and total.
    final extrasSum = r.extras.fold<int>(0, (s, e) => s + e.amount);
    if (r.linehaul == null && r.total != null) {
      r.linehaul = r.total! - extrasSum;
      r.confidence[RateConField.linehaul] = 0.6;
    } else if (r.linehaul != null && r.total != null) {
      final sum = r.linehaul! + extrasSum;
      if (sum != r.total) {
        if (r.linehaul == r.total && extrasSum > 0) {
          // The "rate" line was the all-in total.
          r.linehaul = r.total! - extrasSum;
          r.confidence[RateConField.linehaul] = 0.65;
        } else {
          r.confidence[RateConField.linehaul] = 0.55;
          r.confidence[RateConField.total] = 0.55;
        }
      }
    }
  }

  // --------------------------------------------------------------- details

  void _details(ParsedRateCon r, List<_Line> body, RateConTemplate t) {
    // Miles.
    for (final l in body) {
      if (l.lower.contains('per mile') || l.lower.contains('/mi')) continue;
      final unit = RegExp(
        r'\b(\d{1,3}(?:,\d{3})+|\d{2,5})\s*(?:loaded\s+)?(?:mi|miles)\b',
        caseSensitive: false,
      ).firstMatch(l.text);
      int? miles;
      if (unit != null) {
        miles = int.tryParse(unit.group(1)!.replaceAll(',', ''));
      } else {
        for (final label in t.labels['miles'] ?? const <String>[]) {
          final end = _labelEnd(l.lower, label);
          if (end < 0) continue;
          final m = RegExp(r'^[\s:#\-]*(\d{1,3}(?:,\d{3})+|\d{2,5})\b')
              .firstMatch(l.text.substring(end));
          if (m != null) miles = int.tryParse(m.group(1)!.replaceAll(',', ''));
          break;
        }
      }
      if (miles != null && miles >= 10 && miles <= 6000) {
        r.miles = miles;
        r.confidence[RateConField.miles] = 0.8;
        break;
      }
    }

    // Weight.
    for (final l in body) {
      final unit = RegExp(
        r'\b(\d{1,3}(?:,\d{3})+|\d{3,6})\s*(?:lbs?|pounds)\b',
        caseSensitive: false,
      ).firstMatch(l.text);
      if (unit != null) {
        final w = int.tryParse(unit.group(1)!.replaceAll(',', ''));
        if (w != null && w >= 100 && w <= 200000) {
          r.weightLbs = w;
          r.confidence[RateConField.weight] = 0.8;
          break;
        }
      }
    }

    // Equipment: labeled value first, then any known keyword.
    String? equipmentIn(String lower) {
      for (final e in _equipment.entries) {
        if (_labelEnd(lower, e.key) >= 0) return e.value;
      }
      return null;
    }

    for (final label in t.labels['equipment'] ?? const <String>[]) {
      for (final l in body) {
        final end = _labelEnd(l.lower, label);
        if (end < 0) continue;
        final found = equipmentIn(l.lower.substring(end));
        if (found != null) {
          r.equipment = found;
          r.confidence[RateConField.equipment] = 0.85;
          break;
        }
      }
      if (r.equipment != null) break;
    }
    if (r.equipment == null) {
      for (final l in body) {
        final found = equipmentIn(l.lower);
        if (found != null && found != 'Dry Van') {
          r.equipment = found;
          r.confidence[RateConField.equipment] = 0.6;
          break;
        }
        if (found == 'Dry Van' &&
            RegExp(
              r"\b(53'?|48'?)\s*(?:ft\s*)?(?:dry\s+)?van\b|\bdry van\b",
              caseSensitive: false,
            ).hasMatch(l.text)) {
          r.equipment = found;
          r.confidence[RateConField.equipment] = 0.6;
          break;
        }
      }
    }

    // Commodity.
    for (final label in t.labels['commodity'] ?? const <String>[]) {
      for (final l in body) {
        final end = _labelEnd(l.lower, label);
        if (end < 0 || end - label.length > 12) continue;
        final value = _afterLabel(l, end).split(RegExp(r'\s{2,}')).first.trim();
        if (value.length >= 3 && value.length <= 40 && RegExp('[A-Za-z]{3,}').hasMatch(value)) {
          r.commodity = value;
          r.confidence[RateConField.commodity] = 0.75;
          break;
        }
      }
      if (r.commodity != null) break;
    }
  }
}
