/// Versioned letter templates.
///
/// Templates are plain text files under `assets/letters/`, each with a small
/// front-matter header:
///
/// ```text
/// ---
/// id: records-request
/// version: 1.0.0
/// title: Request to review the brokerage record
/// basis: 49 CFR 371.3(c)
/// updated: 2026-12-17
/// subject: Records request for load {{load.reference}}
/// changes: What changed in this version.
/// ---
/// Body text with {{placeholders}}.
/// ```
///
/// Placeholders use a small Mustache subset: `{{name}}` inserts a value,
/// `{{#name}}…{{/name}}` keeps a block only when the value is non-empty and
/// `{{^name}}…{{/name}}` keeps it only when the value is empty.
library;

class LetterTemplateException implements Exception {
  LetterTemplateException(this.message);
  final String message;
  @override
  String toString() => 'LetterTemplateException: $message';
}

/// Compares dotted version strings numerically (`1.10.0` > `1.9.2`).
int compareVersions(String a, String b) {
  final pa = a.split('.').map((s) => int.tryParse(s) ?? 0).toList();
  final pb = b.split('.').map((s) => int.tryParse(s) ?? 0).toList();
  for (var i = 0; i < 3; i++) {
    final x = i < pa.length ? pa[i] : 0;
    final y = i < pb.length ? pb[i] : 0;
    if (x != y) return x.compareTo(y);
  }
  return 0;
}

/// A rendered letter, ready to send.
class Letter {
  const Letter({
    required this.templateId,
    required this.templateVersion,
    required this.subject,
    required this.body,
  });

  final String templateId;
  final String templateVersion;
  final String subject;
  final String body;
}

class LetterTemplate {
  LetterTemplate({
    required this.id,
    required this.version,
    required this.title,
    required this.subject,
    required this.body,
    this.basis = '',
    this.updated = '',
    this.changes = '',
    this.purpose = '',
  });

  final String id;
  final String version;
  final String title;
  final String subject;
  final String body;
  final String basis;
  final String updated;
  final String changes;
  final String purpose;

  String get key => '$id@$version';

  static final RegExp _frontMatter = RegExp(r'^---\s*\n([\s\S]*?)\n---\s*\n?');

  /// Parses a template file.
  factory LetterTemplate.parse(String source) {
    final text = source.replaceAll('\r\n', '\n');
    final match = _frontMatter.firstMatch(text);
    if (match == null) {
      throw LetterTemplateException('Missing front matter (--- … ---).');
    }
    final meta = <String, String>{};
    for (final line in match.group(1)!.split('\n')) {
      if (line.trim().isEmpty || line.trimLeft().startsWith('#')) continue;
      final i = line.indexOf(':');
      if (i <= 0) {
        throw LetterTemplateException('Bad front matter line: "$line"');
      }
      meta[line.substring(0, i).trim()] = line.substring(i + 1).trim();
    }
    String need(String key) {
      final v = meta[key];
      if (v == null || v.isEmpty) {
        throw LetterTemplateException('Front matter is missing "$key".');
      }
      return v;
    }

    final version = need('version');
    if (!RegExp(r'^\d+\.\d+\.\d+$').hasMatch(version)) {
      throw LetterTemplateException('Version "$version" is not semver (x.y.z).');
    }
    return LetterTemplate(
      id: need('id'),
      version: version,
      title: need('title'),
      subject: need('subject'),
      basis: meta['basis'] ?? '',
      updated: meta['updated'] ?? '',
      changes: meta['changes'] ?? '',
      purpose: meta['purpose'] ?? '',
      body: text.substring(match.end).trim(),
    );
  }

  /// Fills in the template with [values].
  Letter render(Map<String, String> values) => Letter(
    templateId: id,
    templateVersion: version,
    subject: renderTemplate(subject, values).replaceAll(RegExp(r'\s+'), ' ').trim(),
    body: renderTemplate(body, values),
  );

  /// Placeholder names the template uses.
  Set<String> get placeholders {
    final names = <String>{};
    for (final m in RegExp(r'\{\{\s*[#^/]?\s*([\w.]+)\s*\}\}').allMatches('$subject\n$body')) {
      names.add(m.group(1)!);
    }
    return names;
  }
}

final RegExp _section = RegExp(r'\{\{\s*([#^])\s*([\w.]+)\s*\}\}([\s\S]*?)\{\{\s*/\s*\2\s*\}\}');
final RegExp _variable = RegExp(r'\{\{\s*([\w.]+)\s*\}\}');

/// Renders a Mustache-subset template. Unknown variables render empty.
String renderTemplate(String template, Map<String, String> values) {
  bool present(String key) => (values[key] ?? '').trim().isNotEmpty;

  var out = template;
  // Resolve sections until none remain (handles nesting of different keys).
  for (var guard = 0; guard < 20 && _section.hasMatch(out); guard++) {
    out = out.replaceAllMapped(_section, (m) {
      final inverted = m.group(1) == '^';
      final keep = inverted ? !present(m.group(2)!) : present(m.group(2)!);
      return keep ? m.group(3)! : '';
    });
  }
  out = out.replaceAllMapped(_variable, (m) => values[m.group(1)!]?.trim() ?? '');
  // Tidy whitespace left behind by empty sections.
  out = out
      .split('\n')
      .map((l) => l.trimRight())
      .join('\n')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
  return out;
}
